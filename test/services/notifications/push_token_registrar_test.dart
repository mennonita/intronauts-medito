import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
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
    void Function(dynamic staleBody)? onStaleSessionResponse,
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

      // Token activo se limpia de inmediato; revocación pendiente queda en cola en disco.
      expect(prefs.getString(PushTokenRegistrar.registeredTokenKey), isNull);
      final pendingRaw = prefs.getString(PushTokenRegistrar.pendingRevokeKey);
      expect(pendingRaw, isNotNull);
      final pending = jsonDecode(pendingRaw!) as List<dynamic>;
      expect(pending, hasLength(1));
      final firstPending = pending.single as Map<String, dynamic>;
      expect(firstPending['token'], 'shared-device-token-123456');
      expect(firstPending['revocationSecret'], 'secret-1');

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

  group('PUSH-01: deduped pending revocation queue across offline account switches', () {
    test(
      'preserves multiple offline revocations across consecutive account switches and flushes each until confirmed',
      () async {
        final registrar = PushTokenRegistrar(
          apiClient: api,
          prefs: prefs,
          getFcmToken: () async => 'shared-device-token-123456',
          getPlatform: () => 'ios',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        // User A registers online, then signs out offline -> queued (token, secret-a).
        api.nextSecret = 'secret-a';
        await registrar.onSessionReady('user-a');
        api.failAuthRevoke = true;
        await registrar.onSignOutOrDelete();

        // User B registers while secret revoke for A is still failing -> A stays queued.
        api.failSecretRevoke = true;
        api.nextSecret = 'secret-b';
        await registrar.onSessionReady('user-b');

        // User B ALSO signs out offline -> queued (token, secret-b) WITHOUT overwriting A!
        await registrar.onSignOutOrDelete();

        final queuedRaw = prefs.getString(PushTokenRegistrar.pendingRevokeKey);
        expect(queuedRaw, isNotNull);
        final queued = (jsonDecode(queuedRaw!) as List<dynamic>)
            .cast<Map<String, dynamic>>();
        expect(queued, [
          {
            'token': 'shared-device-token-123456',
            'revocationSecret': 'secret-a',
          },
          {
            'token': 'shared-device-token-123456',
            'revocationSecret': 'secret-b',
          },
        ]);

        // Even if User C signs out ONLINE, User A & B's pending revocations must NOT be wiped.
        api.nextSecret = 'secret-c';
        await registrar.onSessionReady('user-c');
        api.failAuthRevoke = false;
        await registrar.onSignOutOrDelete();

        final stillQueued = (jsonDecode(
          prefs.getString(PushTokenRegistrar.pendingRevokeKey)!,
        ) as List<dynamic>).cast<Map<String, dynamic>>();
        expect(stillQueued, hasLength(2));

        // Network returns -> flushPendingRevoke confirms BOTH A and B and clears the queue.
        api.failSecretRevoke = false;
        api.secretRevokes.clear();
        final flushed = await registrar.flushPendingRevoke();
        expect(flushed, isTrue);
        expect(api.secretRevokes, [
          (token: 'shared-device-token-123456', secret: 'secret-a'),
          (token: 'shared-device-token-123456', secret: 'secret-b'),
        ]);
        expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      },
    );

    test(
      'deduplicates identical pending revocations and retains only unconfirmed items on partial flush failure',
      () async {
        // Seed queue with a duplicate entry and a second distinct entry.
        await prefs.setString(
          PushTokenRegistrar.pendingRevokeKey,
          jsonEncode([
            {'token': 'tok-1', 'revocationSecret': 'sec-1'},
            {'token': 'tok-1', 'revocationSecret': 'sec-1'},
            {'token': 'tok-2', 'revocationSecret': 'sec-2'},
          ]),
        );

        final partialApi = _SelectiveFailurePushApiClient(
          failingSecrets: {'sec-2'},
        );
        final registrar = PushTokenRegistrar(
          apiClient: partialApi,
          prefs: prefs,
          getFcmToken: () async => 'tok-3',
          getPlatform: () => 'android',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        // First flush: tok-1/sec-1 succeeds (deduped so called once), tok-2/sec-2 fails and stays queued.
        expect(await registrar.flushPendingRevoke(), isFalse);
        expect(partialApi.attempted, ['tok-1:sec-1', 'tok-2:sec-2']);

        final remaining = (jsonDecode(
          prefs.getString(PushTokenRegistrar.pendingRevokeKey)!,
        ) as List<dynamic>).cast<Map<String, dynamic>>();
        expect(remaining, [
          {'token': 'tok-2', 'revocationSecret': 'sec-2'},
        ]);

        // Second flush after recovery confirms tok-2/sec-2 and empties queue.
        partialApi.failingSecrets.clear();
        expect(await registrar.flushPendingRevoke(), isTrue);
        expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      },
    );

    test(
      'revokes late revocationSecret automatically when logout occurs while registerToken is in flight',
      () async {
        final registerStarted = Completer<void>();
        final registerCompleter = Completer<Map<String, dynamic>>();
        final racingApi = _ControllablePushApiClient(
          onRegister: (token) {
            if (!registerStarted.isCompleted) registerStarted.complete();
            return registerCompleter.future;
          },
        );

        final registrar = PushTokenRegistrar(
          apiClient: racingApi,
          prefs: prefs,
          getFcmToken: () async => 'fcm-token-in-flight',
          getPlatform: () => 'ios',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        // Start session registration; registerToken HTTP call stays in flight.
        final sessionReadyFuture = registrar.onSessionReady('user-a');
        await registerStarted.future;
        expect(registrar.hasInFlightRegistration, isTrue);

        // User signs out while registerToken is still in flight (nothing persisted yet).
        await registrar.onSignOutOrDelete();

        // Now the stale registerToken finally resolves with a server revocationSecret.
        registerCompleter.complete({
          'token': {'brandId': 'brand-1', 'token': 'fcm-token-in-flight'},
          'revocationSecret': 'late-secret-user-a',
        });
        await sessionReadyFuture;

        // Active token prefs MUST stay empty and the late secret MUST be revoked immediately.
        expect(prefs.getString(PushTokenRegistrar.registeredTokenKey), isNull);
        expect(prefs.getString(PushTokenRegistrar.revocationSecretKey), isNull);
        expect(prefs.getString(PushTokenRegistrar.registeredUserIdKey), isNull);
        expect(racingApi.secretRevokes, [
          (token: 'fcm-token-in-flight', secret: 'late-secret-user-a'),
        ]);
        expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      },
    );

    test(
      'queues late revocationSecret for retry when logout occurs during registerToken and immediate revoke fails offline',
      () async {
        final registerStarted = Completer<void>();
        final registerCompleter = Completer<Map<String, dynamic>>();
        final racingApi = _ControllablePushApiClient(
          onRegister: (token) {
            if (!registerStarted.isCompleted) registerStarted.complete();
            return registerCompleter.future;
          },
        )..failSecretRevoke = true;

        final registrar = PushTokenRegistrar(
          apiClient: racingApi,
          prefs: prefs,
          getFcmToken: () async => 'fcm-token-offline-race',
          getPlatform: () => 'android',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        final sessionReadyFuture = registrar.onSessionReady('user-a');
        await registerStarted.future;

        await registrar.onSignOutOrDelete();

        registerCompleter.complete({
          'token': {'brandId': 'brand-1', 'token': 'fcm-token-offline-race'},
          'revocationSecret': 'late-offline-secret-a',
        });
        await sessionReadyFuture;

        // Immediate revoke failed offline -> persisted in pending_push_token_revoke!
        final queuedRaw = prefs.getString(PushTokenRegistrar.pendingRevokeKey);
        expect(queuedRaw, isNotNull);
        expect(jsonDecode(queuedRaw!), [
          {
            'token': 'fcm-token-offline-race',
            'revocationSecret': 'late-offline-secret-a',
          },
        ]);

        // Once back online, flushPendingRevoke revokes it and clears the queue.
        racingApi.failSecretRevoke = false;
        expect(await registrar.flushPendingRevoke(), isTrue);
        expect(racingApi.secretRevokes, [
          (token: 'fcm-token-offline-race', secret: 'late-offline-secret-a'),
        ]);
        expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      },
    );

    test(
      'revokes stale user-a late registration without clobbering user-b when account switches mid-registerToken',
      () async {
        final userARegisterStarted = Completer<void>();
        final userARegisterCompleter = Completer<Map<String, dynamic>>();
        var registerCalls = 0;

        final racingApi = _ControllablePushApiClient(
          onRegister: (token) {
            registerCalls++;
            if (registerCalls == 1) {
              if (!userARegisterStarted.isCompleted) {
                userARegisterStarted.complete();
              }
              return userARegisterCompleter.future;
            }
            return Future.value({
              'token': {'brandId': 'brand-1', 'token': token},
              'revocationSecret': 'secret-user-b',
            });
          },
        );

        final registrar = PushTokenRegistrar(
          apiClient: racingApi,
          prefs: prefs,
          getFcmToken: () async => 'shared-fcm-token',
          getPlatform: () => 'ios',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        // User A registration starts and hangs in flight.
        final userAFuture = registrar.onSessionReady('user-a');
        await userARegisterStarted.future;

        // Account switches directly to User B (e.g. email recovery).
        await registrar.onSessionReady('user-b');
        expect(
          prefs.getString(PushTokenRegistrar.registeredUserIdKey),
          'user-b',
        );
        expect(
          prefs.getString(PushTokenRegistrar.revocationSecretKey),
          'secret-user-b',
        );

        // Now User A's stale registration resolves late -> revokes A, keeps B intact!
        userARegisterCompleter.complete({
          'token': {'brandId': 'brand-1', 'token': 'shared-fcm-token'},
          'revocationSecret': 'late-secret-user-a',
        });
        await userAFuture;

        expect(racingApi.secretRevokes, [
          (token: 'shared-fcm-token', secret: 'late-secret-user-a'),
        ]);
        expect(
          prefs.getString(PushTokenRegistrar.registeredUserIdKey),
          'user-b',
        );
        expect(
          prefs.getString(PushTokenRegistrar.revocationSecretKey),
          'secret-user-b',
        );
      },
    );

    test(
      'PUSH-01 (real HttpApiService): delivers late revocationSecret and revokes token when logout/recovery bumps authEpoch mid-registerToken',
      () async {
        final registerStarted = Completer<void>();
        final registerResponse = Completer<HttpClientResponse>();
        final requests = <({String method, String path, Object? body})>[];

        final fakeHttpClient = _ScriptedHttpClient((method, uri, body) {
          requests.add((method: method, path: uri.path, body: body));
          if (method == 'POST' && uri.path.endsWith('push/tokens')) {
            if (!registerStarted.isCompleted) registerStarted.complete();
            return registerResponse.future;
          }
          if (method == 'POST' && uri.path.endsWith('push/tokens/revoke')) {
            return Future<HttpClientResponse>.value(
              _FakeHttpClientResponse(HttpStatus.noContent, ''),
            );
          }
          return Future<HttpClientResponse>.value(
            _FakeHttpClientResponse(HttpStatus.ok, '{}'),
          );
        });

        final http = HttpOverrides.runZoned(
          () => HttpApiService.internal(
            authService: _NoopAuthApiService(),
            baseUrlForTesting: 'https://api.example.test/medito/v1/',
          ),
          createHttpClient: (_) => fakeHttpClient,
        )..setAuthHeader('session-a-access-token');

        final registrar = PushTokenRegistrar(
          apiClient: HttpPushTokenApiClient(http),
          prefs: prefs,
          getFcmToken: () async => 'real-http-fcm-token',
          getPlatform: () => 'ios',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        // Start registration through the REAL HttpApiService.
        final registrationFuture = registrar.onSessionReady('user-a');
        await registerStarted.future;
        expect(registrar.hasInFlightRegistration, isTrue);

        // Logout / session recovery advances http.authEpoch while POST push/tokens is in flight!
        await http.clearLocalAuth();
        await registrar.onSignOutOrDelete();

        // Now the stale 201 response arrives with server-issued revocationSecret.
        registerResponse.complete(
          _FakeHttpClientResponse(
            HttpStatus.created,
            jsonEncode({
              'token': {'brandId': 'brand-1', 'token': 'real-http-fcm-token'},
              'revocationSecret': 'late-http-revocation-secret',
            }),
          ),
        );
        await registrationFuture;

        // 1. Active token prefs must remain completely empty (UnauthorizedError still thrown).
        expect(prefs.getString(PushTokenRegistrar.registeredTokenKey), isNull);
        expect(prefs.getString(PushTokenRegistrar.revocationSecretKey), isNull);
        expect(prefs.getString(PushTokenRegistrar.registeredUserIdKey), isNull);
        // 2. PushTokenRegistrar received the late revocationSecret and immediately revoked it!
        expect(
          requests.map((r) => '${r.method} ${r.path}').toList(),
          [
            'POST /medito/v1/push/tokens',
            'POST /medito/v1/push/tokens/revoke',
          ],
        );
        expect(requests.last.body, {
          'token': 'real-http-fcm-token',
          'revocationSecret': 'late-http-revocation-secret',
        });
        expect(prefs.getString(PushTokenRegistrar.pendingRevokeKey), isNull);
      },
    );

    test(
      'PUSH-01 (real HttpApiService): revokes late registration when replaceSessionAuthHeader rotates session before PushTokenRegistrar is notified',
      () async {
        final registerStarted = Completer<void>();
        final registerResponse = Completer<HttpClientResponse>();
        final requests = <({String method, String path, Object? body})>[];

        final fakeHttpClient = _ScriptedHttpClient((method, uri, body) {
          requests.add((method: method, path: uri.path, body: body));
          if (method == 'POST' && uri.path.endsWith('push/tokens')) {
            if (!registerStarted.isCompleted) registerStarted.complete();
            return registerResponse.future;
          }
          if (method == 'POST' && uri.path.endsWith('push/tokens/revoke')) {
            return Future<HttpClientResponse>.value(
              _FakeHttpClientResponse(HttpStatus.noContent, ''),
            );
          }
          return Future<HttpClientResponse>.value(
            _FakeHttpClientResponse(HttpStatus.ok, '{}'),
          );
        });

        final http = HttpOverrides.runZoned(
          () => HttpApiService.internal(
            authService: _NoopAuthApiService(),
            baseUrlForTesting: 'https://api.example.test/medito/v1/',
          ),
          createHttpClient: (_) => fakeHttpClient,
        )..setAuthHeader('session-a-access-token');

        final registrar = PushTokenRegistrar(
          apiClient: HttpPushTokenApiClient(http),
          prefs: prefs,
          getFcmToken: () async => 'recovery-race-fcm-token',
          getPlatform: () => 'android',
          getAppVersion: () async => '4.2.0',
          isPushEnabled: () => true,
        );

        final registrationFuture = registrar.onSessionReady('user-a');
        await registerStarted.future;

        // Email recovery rotates HTTP credentials BEFORE PushTokenRegistrar sees user-b!
        http.replaceSessionAuthHeader('session-b-access-token');

        // Stale user-a registration finishes with 200 and revocationSecret.
        registerResponse.complete(
          _FakeHttpClientResponse(
            HttpStatus.ok,
            jsonEncode({
              'token': {
                'brandId': 'brand-1',
                'token': 'recovery-race-fcm-token',
              },
              'revocationSecret': 'secret-from-stale-epoch',
            }),
          ),
        );
        await registrationFuture;

        expect(prefs.getString(PushTokenRegistrar.registeredTokenKey), isNull);
        expect(requests, hasLength(2));
        expect(requests.last.path, '/medito/v1/push/tokens/revoke');
        expect(requests.last.body, {
          'token': 'recovery-race-fcm-token',
          'revocationSecret': 'secret-from-stale-epoch',
        });
      },
    );
  });
}

class _ControllablePushApiClient implements PushTokenApiClient {
  _ControllablePushApiClient({required this.onRegister});

  final Future<Map<String, dynamic>> Function(String token) onRegister;
  final secretRevokes = <({String token, String secret})>[];
  bool failSecretRevoke = false;

  @override
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) => onRegister(token);

  @override
  Future<void> revokeTokenAuthenticated({required String token}) async {}

  @override
  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  }) async {
    if (failSecretRevoke) throw const NetworkConnectionError();
    secretRevokes.add((token: token, secret: revocationSecret));
  }
}

class _SelectiveFailurePushApiClient implements PushTokenApiClient {
  _SelectiveFailurePushApiClient({required this.failingSecrets});

  final Set<String> failingSecrets;
  final attempted = <String>[];

  @override
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) async => {'revocationSecret': 'sec-new'};

  @override
  Future<void> revokeTokenAuthenticated({required String token}) async {}

  @override
  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  }) async {
    attempted.add('$token:$revocationSecret');
    if (failingSecrets.contains(revocationSecret)) {
      throw const NetworkConnectionError();
    }
  }
}

class _NoopAuthApiService extends Fake implements AuthApiService {
  @override
  Future<void> clearAuthTokens() async {}
}

class _ScriptedHttpClient extends Fake implements HttpClient {
  _ScriptedHttpClient(this._handler);

  final Future<HttpClientResponse> Function(
    String method,
    Uri uri,
    Object? body,
  )
  _handler;

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> postUrl(Uri url) async =>
      _FakeHttpClientRequest('POST', url, _handler);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async =>
      _FakeHttpClientRequest('DELETE', url, _handler);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeHttpClientRequest('GET', url, _handler);
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  _FakeHttpClientRequest(this.method, this.uri, this._handler);

  @override
  final String method;
  @override
  final Uri uri;
  final Future<HttpClientResponse> Function(
    String method,
    Uri uri,
    Object? body,
  )
  _handler;
  final _headers = _FakeHttpHeaders();
  final _bytes = <int>[];

  @override
  HttpHeaders get headers => _headers;

  @override
  void add(List<int> data) => _bytes.addAll(data);

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  Future<HttpClientResponse> close() {
    final decoded = _bytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(_bytes));
    return _handler(method, uri, decoded);
  }
}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  final _values = <String, String>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = value.toString();
  }

  @override
  String? value(String name) => _values[name.toLowerCase()];
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, this._body);

  @override
  final int statusCode;
  final String _body;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(utf8.encode(_body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
