import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/notifications/push_token_registrar.dart';
import 'package:medito/services/stats_service.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../stats_service_test.mocks.dart';

class _RecordingPushApiClient implements PushTokenApiClient {
  final events = <String>[];
  final registeredPayloads = <Map<String, dynamic>>[];
  final secretRevokes = <({String token, String secret})>[];
  final authRevokes = <String>[];

  bool failAuthRevoke = false;
  bool failSecretRevoke = false;
  String nextSecret = 'secret-1';
  String nextBrandId = '11111111-1111-4111-8111-111111111111';

  @override
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
  }) async {
    events.add('register:$token');
    registeredPayloads.add({
      'token': token,
      'platform': platform,
      'tokenType': tokenType,
      'appVersion': appVersion,
    });
    return {
      'token': {'brandId': nextBrandId, 'token': token},
      'revocationSecret': nextSecret,
    };
  }

  @override
  Future<void> revokeTokenAuthenticated({required String token}) async {
    events.add('auth_revoke:$token');
    if (failAuthRevoke) throw const NetworkConnectionError();
    authRevokes.add(token);
  }

  @override
  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  }) async {
    events.add('secret_revoke:$token');
    if (failSecretRevoke) throw const NetworkConnectionError();
    secretRevokes.add((token: token, secret: revocationSecret));
  }
}

void main() {
  late SharedPreferences prefs;
  late _RecordingPushApiClient api;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    api = _RecordingPushApiClient();
  });

  test(
    'vacía revocación pendiente antes de registrar token y persiste revocationSecret + brandId',
    () async {
      await prefs.setString(
        PushTokenRegistrar.pendingRevokeKey,
        jsonEncode({
          'token': 'old-offline-token-123456',
          'revocationSecret': 'old-secret-xyz',
        }),
      );

      final registrar = PushTokenRegistrar(
        apiClient: api,
        prefs: prefs,
        getFcmToken: () async => 'new-fcm-token-9876543210',
        getPlatform: () => 'ios',
        getAppVersion: () async => '4.2.0',
        isPushEnabled: () => true,
      );

      await registrar.onSessionReady('user-a');

      expect(api.events, [
        'secret_revoke:old-offline-token-123456',
        'register:new-fcm-token-9876543210',
      ]);
      expect(api.secretRevokes.single.secret, 'old-secret-xyz');
      expect(api.registeredPayloads.single, {
        'token': 'new-fcm-token-9876543210',
        'platform': 'ios',
        'tokenType': 'fcm',
        'appVersion': '4.2.0',
      });
      expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      expect(
        prefs.getString(PushTokenRegistrar.registeredTokenKey),
        'new-fcm-token-9876543210',
      );
      expect(
        prefs.getString(PushTokenRegistrar.revocationSecretKey),
        'secret-1',
      );
      expect(
        PushTokenRegistrar.storedBrandId(prefs),
        '11111111-1111-4111-8111-111111111111',
      );
    },
  );

  test('onTokenRefresh revoca el token anterior y registra el nuevo', () async {
    final registrar = PushTokenRegistrar(
      apiClient: api,
      prefs: prefs,
      getFcmToken: () async => 'token-v1-1234567890123456',
      getPlatform: () => 'android',
      getAppVersion: () async => '4.2.0',
      isPushEnabled: () => true,
    );

    await registrar.onSessionReady('user-a');
    api.nextSecret = 'secret-2';
    await registrar.onTokenRefresh('token-v2-1234567890123456');

    expect(api.events, [
      'register:token-v1-1234567890123456',
      'secret_revoke:token-v1-1234567890123456',
      'register:token-v2-1234567890123456',
    ]);
    expect(
      prefs.getString(PushTokenRegistrar.registeredTokenKey),
      'token-v2-1234567890123456',
    );
    expect(prefs.getString(PushTokenRegistrar.revocationSecretKey), 'secret-2');
  });

  test(
    'cierre de sesión sin conexión guarda pending_push_token_revoke y el siguiente arranque lo revoca antes del nuevo usuario',
    () async {
      final registrar = PushTokenRegistrar(
        apiClient: api,
        prefs: prefs,
        getFcmToken: () async => 'shared-device-token-123456',
        getPlatform: () => 'android',
        getAppVersion: () async => '4.2.0',
        isPushEnabled: () => true,
      );

      await registrar.onSessionReady('user-a');
      api.failAuthRevoke = true;

      await registrar.onSignOutOrDelete();

      // Token activo se limpia de inmediato; revocación pendiente queda en disco.
      expect(prefs.getString(PushTokenRegistrar.registeredTokenKey), isNull);
      final pendingRaw = prefs.getString(PushTokenRegistrar.pendingRevokeKey);
      expect(pendingRaw, isNotNull);
      final pending = jsonDecode(pendingRaw!) as Map<String, dynamic>;
      expect(pending['token'], 'shared-device-token-123456');
      expect(pending['revocationSecret'], 'secret-1');

      // Al volver la red con user-b, primero revoca user-a y luego registra user-b.
      api.failAuthRevoke = false;
      api.nextSecret = 'secret-user-b';
      await registrar.onSessionReady('user-b');

      expect(api.events, [
        'register:shared-device-token-123456',
        'auth_revoke:shared-device-token-123456',
        'secret_revoke:shared-device-token-123456',
        'register:shared-device-token-123456',
      ]);
      expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      expect(
        prefs.getString(PushTokenRegistrar.registeredUserIdKey),
        'user-b',
      );
    },
  );

  test(
    'targetAccountHash permite el usuario destinatario y descarta en silencio tras cambio de cuenta',
    () {
      const brandId = '11111111-1111-4111-8111-111111111111';
      const userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      const userB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

      final hashForA = PushTokenRegistrar.computeTargetAccountHash(
        brandId: brandId,
        userId: userA,
      );
      final privatePayloadForA = <String, dynamic>{
        'isPrivate': 'true',
        'targetScope': 'sangha',
        'targetAccountHash': hashForA,
        'protectedTitle': 'Aviso de tu sangha',
        'protectedBody': 'Nos vemos hoy a las 19:00.',
      };

      // Mismo usuario -> permitido.
      expect(
        PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
          data: privatePayloadForA,
          currentUserId: userA,
          brandId: brandId,
        ),
        isTrue,
      );

      // Cambio de cuenta a userB -> descartado en silencio.
      expect(
        PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
          data: privatePayloadForA,
          currentUserId: userB,
          brandId: brandId,
        ),
        isFalse,
      );

      // Sin sesión -> descartado.
      expect(
        PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
          data: privatePayloadForA,
          currentUserId: null,
          brandId: brandId,
        ),
        isFalse,
      );

      // Notificación privada sin targetAccountHash -> descartada (fail-closed).
      expect(
        PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
          data: {'isPrivate': 'true', 'protectedTitle': 'Secreta'},
          currentUserId: userA,
          brandId: brandId,
        ),
        isFalse,
      );

      // Notificación pública normal -> permitida.
      expect(
        PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
          data: {'targetScope': 'all', 'isPrivate': 'false'},
          currentUserId: userB,
          brandId: brandId,
        ),
        isTrue,
      );
    },
  );

  test(
    'StatsService envía stateVersion y recarga el servidor ante 409 state_version_conflict',
    () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.isLoggedIn: true,
        SharedPreferenceConstants.serverUserId: 'u-1',
      });
      final localPrefs = await SharedPreferences.getInstance();
      final mockHttp = MockHttpApiService();
      StatsSnapshot? reloadedSnapshot;

      final service = StatsService(
        httpApiService: mockHttp,
        prefs: localPrefs,
        onStateVersionConflict: (snapshot) => reloadedSnapshot = snapshot,
      );

      var getCount = 0;
      when(mockHttp.getRequest(HTTPConstants.allStats)).thenAnswer((_) async {
        getCount++;
        return {
          ...LocalAllStats.empty().toAllStats().toJson(),
          'client_seq': getCount == 1 ? 10 : 12,
          'stateVersion': getCount == 1 ? 3 : 5,
        };
      });

      await service.fetchAllStats();
      expect(service.stateVersion, 3);

      when(
        mockHttp.postRequest(HTTPConstants.allStats, body: anyNamed('body')),
      ).thenThrow(
        const ApiRejectedError(statusCode: 409, code: 'state_version_conflict'),
      );

      final result = await service.postStats(
        LocalAllStats.empty(),
        clientSeq: 11,
      );

      expect(result?.applied, isFalse);
      expect(result?.clientSeq, 12);
      expect(service.stateVersion, 5);
      expect(reloadedSnapshot?.clientSeq, 12);
      final postedBody =
          verify(
                mockHttp.postRequest(
                  HTTPConstants.allStats,
                  body: captureAnyNamed('body'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(postedBody['stateVersion'], 3);
    },
  );

  test(
    'FavoritesRepositoryImpl envía stateVersion y recarga del servidor ante 409 state_version_conflict',
    () async {
      SharedPreferences.setMockInitialValues({});
      final localPrefs = await SharedPreferences.getInstance();
      final mockHttp = MockHttpApiService();
      List<FavoriteItem>? reloaded;

      final repo = FavoritesRepositoryImpl(
        httpApiService: mockHttp,
        prefs: localPrefs,
        onStateVersionConflict: (items) => reloaded = items,
      );

      var getCount = 0;
      when(mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((_) async {
        getCount++;
        return {
          'stateVersion': getCount == 1 ? 2 : 4,
          'results': [
            {
              'id': getCount == 1 ? 'track-1' : 'track-server-newer',
              'type': 'track',
              'timestamp': 1000,
              'title': 'Respiración',
              'subtitle': '',
              'path': '/tracks/1',
            },
          ],
        };
      });

      final initial = await repo.loadFavoritesFromServer();
      expect(initial.single.id, 'track-1');
      expect(repo.stateVersion, 2);

      when(
        mockHttp.postRequest(HTTPConstants.favorites, body: anyNamed('body')),
      ).thenThrow(
        const ApiRejectedError(statusCode: 409, code: 'state_version_conflict'),
      );

      await repo.syncWithServer(initial);

      expect(repo.stateVersion, 4);
      expect(reloaded?.single.id, 'track-server-newer');
      expect((await repo.loadFavorites()).single.id, 'track-server-newer');
      expect(repo.hasPendingSync, isFalse);
    },
  );
}
