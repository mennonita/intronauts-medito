// Cold-start token handling:
//
//   1. HttpApiService waits for an access token before sending a request
//      that has no auth header (early GET /stats, /packs, /home used to go
//      out token-less, 401, then refresh in parallel with the auth repo).
//   2. AuthApiService shares one IN-FLIGHT refresh per refresh token, across
//      its instances. The server does not rotate refresh tokens, so a
//      finished refresh must never be reused (its access token expires).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/constants.dart' hide AuthTokens;
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/auth/auth_tokens.dart';
import 'package:medito/services/analytics/crashlytics_service.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/secure_storage_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthApiService extends Mock implements AuthApiService {}

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _MockCrashlyticsService extends Mock implements CrashlyticsService {}

void main() {
  group('HttpApiService token wait', () {
    late HttpApiService service;

    setUp(() {
      service = HttpApiService.internal(authService: _MockAuthApiService());
    });

    test('asks for a token when the auth header is missing', () async {
      var calls = 0;
      service.setTokenSupplier(() async {
        calls++;
        service.setAuthHeader('fresh-access-token');
      });

      await service.awaitAuthHeaderForTesting();
      await service.awaitAuthHeaderForTesting();

      expect(calls, 1);
    });

    test('does not ask when a header is already set', () async {
      var calls = 0;
      service.setAuthHeader('existing-token');
      service.setTokenSupplier(() async => calls++);

      await service.awaitAuthHeaderForTesting();

      expect(calls, 0);
    });

    test('a failing supplier does not fail the request', () async {
      service.setTokenSupplier(() async => throw Exception('offline'));

      await expectLater(service.awaitAuthHeaderForTesting(), completes);
    });

    test('concurrent requests share one supplier call', () async {
      var calls = 0;
      final gate = Completer<void>();
      service.setTokenSupplier(() async {
        calls++;
        await gate.future;
        service.setAuthHeader('fresh-access-token');
      });

      final waits = [
        service.awaitAuthHeaderForTesting(),
        service.awaitAuthHeaderForTesting(),
        service.awaitAuthHeaderForTesting(),
      ];
      gate.complete();
      await Future.wait(waits);

      expect(calls, 1);
    });

    test(
      'after a failure, requests stop waiting until a token is set',
      () async {
        var calls = 0;
        service.setTokenSupplier(() async {
          calls++;
          throw const NetworkConnectionError();
        });

        await service.awaitAuthHeaderForTesting();
        await service.awaitAuthHeaderForTesting();
        expect(calls, 1, reason: 'offline: the second request must not wait');

        service.setAuthHeader('fresh-access-token');
        service.clearAuthHeader();
        await service.awaitAuthHeaderForTesting();
        expect(calls, 2, reason: 'a successful sign-in ends the cooldown');
      },
    );
  });

  group('HttpApiService refresh after sign-out', () {
    test('a refresh that lands after clearLocalAuth is dropped', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.isLoggedIn: true,
      });
      final auth = _MockAuthApiService();
      final service = HttpApiService.internal(authService: auth);
      final pending = Completer<AuthTokens>();
      when(() => auth.getStoredRefreshToken()).thenAnswer((_) async => 'R');
      when(() => auth.refreshToken('R')).thenAnswer((_) => pending.future);
      when(() => auth.clearAuthTokens()).thenAnswer((_) async {});

      final refresh = service.refreshTokenForTesting();
      await pumpEventQueue();
      await service.clearLocalAuth();
      pending.complete(
        AuthTokens(
          accessToken: 'deleted-account-access',
          refreshToken: 'R',
          expiresIn: 7200,
          clientId: 'deleted-client',
        ),
      );

      await expectLater(refresh, throwsA(isA<UnauthorizedError>()));
      expect((await service.diagnoseSecurity())['has_auth_header'], isFalse);
    });

    test(
      'AUTH-01: replaceSessionAuthHeader bumps epoch so an in-flight refresh from the previous session is discarded without overwriting the new token',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.isLoggedIn: true,
        });
        final auth = _MockAuthApiService();
        final service = HttpApiService.internal(authService: auth);
        final pending = Completer<AuthTokens>();
        when(() => auth.getStoredRefreshToken()).thenAnswer((_) async => 'R-old');
        when(() => auth.refreshToken('R-old')).thenAnswer((_) => pending.future);

        final epochBefore = service.authEpoch;
        final refresh = service.refreshTokenForTesting();
        await pumpEventQueue();

        service.replaceSessionAuthHeader('recovered-access-token');
        expect(service.authEpoch, epochBefore + 1);
        expect(service.accessToken, 'recovered-access-token');

        pending.complete(
          AuthTokens(
            accessToken: 'stale-old-access',
            refreshToken: 'R-old',
            expiresIn: 7200,
            clientId: 'old-client',
          ),
        );

        await expectLater(refresh, throwsA(isA<UnauthorizedError>()));
        expect(service.accessToken, 'recovered-access-token');
      },
    );

    test(
      'AUTH-01: regular getRequest 401 retry discards stale-generation response when session switches mid-retry',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.isLoggedIn: true,
          SharedPreferenceConstants.userId: 'user-a',
        });
        final auth = _MockAuthApiService();
        when(() => auth.getStoredRefreshToken()).thenAnswer((_) async => 'R-a');
        when(() => auth.refreshToken('R-a')).thenAnswer(
          (_) async => AuthTokens(
            accessToken: 'refreshed-a',
            refreshToken: 'R-a',
            expiresIn: 7200,
            clientId: 'user-a',
          ),
        );

        final retryReachedServer = Completer<void>();
        final releaseRetryResponse = Completer<void>();
        var requestCount = 0;

        final localServer = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() => localServer.close(force: true));

        localServer.listen((request) async {
          requestCount++;
          await request.drain<void>();
          if (requestCount == 1) {
            request.response.statusCode = HttpStatus.unauthorized;
            request.response.write('{"error":"expired"}');
            await request.response.close();
            return;
          }
          retryReachedServer.complete();
          await releaseRetryResponse.future;
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.json;
          request.response.write('{"user":"stale-user-a-data"}');
          await request.response.close();
        });

        final service = HttpApiService.internal(
          authService: auth,
          baseUrlForTesting:
              'http://${localServer.address.host}:${localServer.port}/',
        );
        service.setAuthHeader('expired-a');

        final future = service.getRequest('me');
        final expectation = expectLater(
          future,
          throwsA(isA<UnauthorizedError>()),
        );

        await retryReachedServer.future;
        // Session switches via email recovery while the regular retry is in flight.
        service.replaceSessionAuthHeader('recovered-user-b-token');
        releaseRetryResponse.complete();

        await expectation;
        expect(service.accessToken, 'recovered-user-b-token');
      },
    );
  });

  group('AuthApiService refresh sharing', () {
    late HttpServer server;
    late int hits;
    late int status;
    late Completer<void> gate;
    late _MockSecureStorageService storage;
    late String clientId;
    late String? email;

    AuthApiService newService() => AuthApiService(
      secureStorage: storage,
      baseUrl: 'http://${server.address.host}:${server.port}/',
      customApiKey: 'test-key',
      crashlyticsService: _MockCrashlyticsService(),
    );

    setUp(() async {
      AuthApiService.clearRefreshCache();
      hits = 0;
      status = 200;
      gate = Completer<void>()..complete();
      clientId = 'client';
      email = null;
      storage = _MockSecureStorageService();
      when(
        () => storage.storeRefreshToken(
          any(),
          expectedEpoch: any(named: 'expectedEpoch'),
          currentEpoch: any(named: 'currentEpoch'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => storage.clearRefreshToken(
          expectedEpoch: any(named: 'expectedEpoch'),
          currentEpoch: any(named: 'currentEpoch'),
        ),
      ).thenAnswer((_) async {});

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        hits++;
        final sent = jsonDecode(await utf8.decodeStream(request)) as Map;
        await gate.future;
        request.response.statusCode = status;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode(
            status == 200
                ? {
                    'access_token': 'access-$hits',
                    // Like the real server: the same refresh token comes back.
                    'refresh_token': sent['refresh_token'],
                    'expires_in': 7200,
                    'client_id': clientId,
                    'email': email,
                  }
                : {'error': 'server'},
          ),
        );
        await request.response.close();
      });
    });

    tearDown(() async {
      AuthApiService.clearRefreshCache();
      await server.close(force: true);
    });

    test(
      'concurrent refreshes from two instances hit the server once',
      () async {
        gate = Completer<void>();
        final a = newService().refreshToken('R');
        final b = newService().refreshToken('R');
        gate.complete();

        final results = await Future.wait([a, b]);

        expect(hits, 1);
        expect(results[0].accessToken, results[1].accessToken);
      },
    );

    test(
      'a refresh after the previous one finished reaches the server',
      () async {
        final first = await newService().refreshToken('R');
        final again = await newService().refreshToken('R');

        expect(hits, 2);
        expect(again.accessToken, isNot(first.accessToken));
      },
    );

    test(
      'clearRefreshCache stops later callers joining the old refresh',
      () async {
        gate = Completer<void>();
        final before = newService().refreshToken('R');
        AuthApiService.clearRefreshCache();
        final after = newService().refreshToken('R');
        gate.complete();
        await Future.wait([before, after]);

        expect(hits, 2);
      },
    );

    test('an email is not carried over to a different client', () async {
      final api = newService();
      email = 'old@example.com';
      clientId = 'email-client';
      await api.refreshToken('R-email');

      email = null;
      clientId = 'anonymous-client';
      final anon = await api.refreshToken('R-anon');

      expect(anon.email, isNull);
    });

    test(
      'the same client keeps its email when the response omits it',
      () async {
        final api = newService();
        email = 'user@example.com';
        await api.refreshToken('R');

        email = null;
        final again = await api.refreshToken('R');

        expect(again.email, 'user@example.com');
      },
    );

    test('a failed refresh is not cached', () async {
      status = 500;
      await expectLater(newService().refreshToken('R'), throwsA(anything));

      status = 200;
      await newService().refreshToken('R');

      expect(hits, 2);
    });

    test(
      'AUTH-01: in-flight AuthApiService refresh resolving after replaceSessionAuthHeader never overwrites recovered refresh token or access token',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.isLoggedIn: true,
        });
        await SharedPreferences.getInstance();

        String? storedRefreshToken = 'R-old';
        final storedWrites = <String>[];
        when(
          () => storage.getRefreshToken(),
        ).thenAnswer((_) async => storedRefreshToken);
        when(
          () => storage.storeRefreshToken(
            any(),
            expectedEpoch: any(named: 'expectedEpoch'),
            currentEpoch: any(named: 'currentEpoch'),
          ),
        ).thenAnswer((inv) async {
          final value = inv.positionalArguments.single as String;
          storedWrites.add(value);
          storedRefreshToken = value;
        });

        gate = Completer<void>();
        final authApi = newService();
        final http = HttpApiService.internal(authService: authApi);
        http.setAuthHeader('old-access-token');

        // Start an in-flight refresh on the old session.
        final inFlightRefresh = http.refreshTokenForTesting();
        // Wait until the refresh POST actually reaches the server.
        while (hits == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        // Email recovery occurs while the old refresh is in flight:
        // replaces HTTP session token (bumping epoch) and stores recovered refresh token.
        http.replaceSessionAuthHeader('recovered-access-token');
        await storage.storeRefreshToken('R-recovered');
        expect(storedRefreshToken, 'R-recovered');

        // Now release the slow refresh response for 'R-old'.
        gate.complete();

        await expectLater(inFlightRefresh, throwsA(isA<UnauthorizedError>()));

        // Recovered access token and refresh token must remain completely untouched.
        expect(http.accessToken, 'recovered-access-token');
        expect(storedRefreshToken, 'R-recovered');
        expect(storedWrites, ['R-recovered']);
      },
    );

    test(
      'AUTH-01: independent AuthApiService instance also aborts persistence after HttpApiService.replaceSessionAuthHeader',
      () async {
        final storedWrites = <String>[];
        when(
          () => storage.storeRefreshToken(
            any(),
            expectedEpoch: any(named: 'expectedEpoch'),
            currentEpoch: any(named: 'currentEpoch'),
          ),
        ).thenAnswer((inv) async {
          storedWrites.add(inv.positionalArguments.single as String);
        });

        gate = Completer<void>();
        // Simulate AuthRepository's separate AuthApiService instance.
        final repoAuthApi = newService();
        final http = HttpApiService.internal(authService: _MockAuthApiService());

        final refreshFuture = repoAuthApi.refreshToken('R-old-ephemeral');
        while (hits == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        // Recovery rotates session on HttpApiService -> bumps global auth epoch.
        http.replaceSessionAuthHeader('recovered-user-b-access');
        gate.complete();

        await expectLater(refreshFuture, throwsA(isA<UnauthorizedError>()));
        expect(storedWrites, isEmpty);
        expect(http.accessToken, 'recovered-user-b-access');
      },
    );
  });
}
