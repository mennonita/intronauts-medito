import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/notifications/push_token_registrar.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/views/account/email_link_sheet.dart';
import 'package:medito/views/account/paused_membership_screen.dart';
import 'package:medito/views/social/social_gate.dart';
import 'package:mocktail/mocktail.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../social/fake_social_repository.dart';

class _FakeEmailLinkClient implements EmailLinkClient {
  String? requestedEmail;
  String? confirmedEmail;
  String? confirmedCode;
  EmailLinkConfirmResult confirmResult = const EmailLinkConfirmResult(
    reloadState: false,
    email: 'alumno@casatibet.org.mx',
  );
  Object? confirmError;

  @override
  Future<void> requestCode(String email) async {
    requestedEmail = email;
  }

  @override
  Future<EmailLinkConfirmResult> confirmCode({
    required String email,
    required String code,
  }) async {
    confirmedEmail = email;
    confirmedCode = code;
    if (confirmError != null) throw confirmError!;
    return confirmResult;
  }
}

void main() {
  test('MeModel mantiene compatibilidad con JSON mínimo {id, email} y sanghaAccess', () {
    final minimal = MeModel.fromJson({'id': 'u-1', 'email': 'uno@ejemplo.mx'});
    expect(minimal.id, 'u-1');
    expect(minimal.email, 'uno@ejemplo.mx');
    expect(minimal.verifiedEmail, isNull);
    expect(minimal.sanghaAccess, isNull);
    expect(minimal.isSanghaPaused, isFalse);

    final full = MeModel.fromJson({
      'id': 'u-2',
      'email': null,
      'verifiedEmail': 'verificado@casatibet.org.mx',
      'sanghaAccess': {
        'status': 'paused',
        'activeSanghaIds': <String>[],
        'pausedSanghas': [
          {
            'id': 's-1',
            'name': 'Sangha Ciudad de México',
            'contactName': 'Coordinación CDMX',
            'contactEmail': 'coordinacion@casatibet.org.mx',
            'contactPhone': '+52 55 1234 5678',
            'contactNote': 'Horario de atención: lunes a viernes.',
          },
        ],
      },
    });
    expect(full.isSanghaPaused, isTrue);
    expect(full.effectiveEmail, 'verificado@casatibet.org.mx');
    expect(full.sanghaAccess!.pausedSanghas.single.name, 'Sangha Ciudad de México');
  });

  testWidgets(
    'PausedMembershipScreen muestra texto neutral, contacto general, cero palabras de pago y herramientas abiertas',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var openedTimer = false;
      var openedCalendar = false;
      var openedSadhanas = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PausedMembershipScreen(
            pausedSanghas: const [
              PausedSanghaContact(
                id: 'sangha-cdmx',
                name: 'Sangha Ciudad de México',
                contactName: 'Laura Méndez',
                contactEmail: 'cdmx@casatibet.org.mx',
                contactPhone: '+52 55 0000 0000',
                contactNote: 'Escríbenos de lunes a viernes de 10:00 a 18:00.',
              ),
            ],
            onOpenTimer: () => openedTimer = true,
            onOpenCalendar: () => openedCalendar = true,
            onOpenSadhanas: () => openedSadhanas = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Copia neutral exacta exigida por cumplimiento App Store / Google Play México.
      expect(
        find.text(
          'Tu acceso de alumno está pausado. Comunícate con la coordinación de tu sangha para revisar tu estatus.',
        ),
        findsOneWidget,
      );

      // Contacto general de coordinación visible.
      expect(find.text('Sangha Ciudad de México'), findsOneWidget);
      expect(find.textContaining('Laura Méndez'), findsOneWidget);
      expect(find.text('cdmx@casatibet.org.mx'), findsOneWidget);
      expect(find.text('+52 55 0000 0000'), findsOneWidget);

      // Cumplimiento estricto: cero menciones de precios, pagos, cobros o desbloqueo.
      final allVisibleText = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => (t.data ?? t.textSpan?.toPlainText() ?? '').toLowerCase())
          .join(' ');
      const forbiddenTerms = [
        'precio',
        'cuota',
        'mensualidad',
        'pagar',
        'pago',
        'stripe',
        'mercado pago',
        'mercadopago',
        'checkout',
        'whatsapp',
        'qr',
        'desbloquear',
        'mxn',
        '\$',
      ];
      for (final term in forbiddenTerms) {
        expect(
          allVisibleText.contains(term),
          isFalse,
          reason: 'No debe aparecer "$term" en PausedMembershipScreen',
        );
      }

      // Herramientas públicas siguen accesibles.
      await tester.ensureVisible(find.byKey(const ValueKey('paused_open_timer')));
      await tester.tap(find.byKey(const ValueKey('paused_open_timer')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('paused_open_calendar')),
      );
      await tester.tap(find.byKey(const ValueKey('paused_open_calendar')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('paused_open_sadhanas')),
      );
      await tester.tap(find.byKey(const ValueKey('paused_open_sadhanas')));

      expect(openedTimer, isTrue);
      expect(openedCalendar, isTrue);
      expect(openedSadhanas, isTrue);
    },
  );

  testWidgets('SocialGate intercepta sanghaAccess pausado y muestra PausedMembershipScreen', (
    tester,
  ) async {
    final repo = FakeSocialRepository();
    await tester.pumpWidget(
      await socialTestApp(
        repository: repo,
        overrides: [
          sanghaAccessProvider.overrideWithValue(
            const SanghaAccessInfo(
              status: 'paused',
              pausedSanghas: [
                PausedSanghaContact(
                  id: 's1',
                  name: 'Sangha Monterrey',
                  contactEmail: 'mty@casatibet.org.mx',
                ),
              ],
            ),
          ),
        ],
        child: SocialGate(
          title: 'Comunidad',
          builder: (_) => const Scaffold(body: Text('CONTENIDO PRIVADO')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PausedMembershipScreen), findsOneWidget);
    expect(find.text('CONTENIDO PRIVADO'), findsNothing);
    expect(find.text('Sangha Monterrey'), findsOneWidget);
  });

  testWidgets(
    'SocialGate intercepta ApiRejectedError(code: membership_paused)',
    (tester) async {
      final repo = FakeSocialRepository()
        ..errors['fetchMe'] = const ApiRejectedError(
          statusCode: 403,
          code: 'membership_paused',
        );

      await tester.pumpWidget(
        await socialTestApp(
          repository: repo,
          overrides: [sanghaAccessProvider.overrideWithValue(null)],
          child: SocialGate(
            title: 'Grupos',
            builder: (_) => const Scaffold(body: Text('CONTENIDO PRIVADO')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PausedMembershipScreen), findsOneWidget);
      expect(find.text('CONTENIDO PRIVADO'), findsNothing);
    },
  );

  testWidgets('EmailLinkSheet solicita OTP y muestra error claro si la fusión está bloqueada', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fakeClient = _FakeEmailLinkClient()
      ..confirmError = const ApiRejectedError(
        statusCode: 409,
        code: 'recovery_merge_blocked_non_empty_account',
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpApiServiceProvider.overrideWithValue(HttpApiService.internal()),
          emailLinkClientProvider.overrideWithValue(fakeClient),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: EmailLinkSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('email_link_email_field')),
      'Alumno@CasaTibet.org.mx',
    );
    await tester.tap(find.byKey(const ValueKey('email_link_submit')));
    await tester.pumpAndSettle();

    expect(fakeClient.requestedEmail, 'alumno@casatibet.org.mx');
    expect(find.byKey(const ValueKey('email_link_code_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('email_link_code_field')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('email_link_submit')));
    await tester.pumpAndSettle();

    expect(fakeClient.confirmedCode, '123456');
    expect(
      find.textContaining('no puede combinarse automáticamente'),
      findsOneWidget,
    );
  });

  testWidgets(
    'AUTH-01 & PUSH-01: EmailLinkSheet recovery bumps HTTP session generation, resets auth repo, and registers push token for recovered account',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        PushTokenRegistrar.registeredUserIdKey: 'anon-old-user',
        PushTokenRegistrar.registeredTokenKey: 'device-fcm-token-12345',
        PushTokenRegistrar.revocationSecretKey: 'secret-old-user',
      });
      final prefs = await SharedPreferences.getInstance();
      final http = HttpApiService.internal()..setAuthHeader('old-anon-token');
      final initialEpoch = http.authEpoch;

      final fakeAuthRepo = _SpyAuthRepository();
      final pushApi = _SpyPushTokenApiClient();
      final pushRegistrar = PushTokenRegistrar(
        apiClient: pushApi,
        prefs: prefs,
        getFcmToken: () async => 'device-fcm-token-12345',
        getPlatform: () => 'ios',
        getAppVersion: () async => '4.2.0',
        isPushEnabled: () => true,
      );

      final fakeClient = _FakeEmailLinkClient()
        ..confirmResult = const EmailLinkConfirmResult(
          reloadState: true,
          email: 'recuperado@casatibet.org.mx',
          accessToken: 'recovered-access-token',
          refreshToken: 'recovered-refresh-token',
        );

      const secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(secureStorageChannel, null),
      );

      var meFetches = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            authRepositorySyncProvider.overrideWithValue(fakeAuthRepo),
            emailLinkClientProvider.overrideWithValue(fakeClient),
            pushTokenRegistrarProvider.overrideWithValue(pushRegistrar),
            favoritesNotifierProvider.overrideWith(_NoopFavoritesNotifier.new),
            meProvider.overrideWith((_) async {
              meFetches++;
              return const MeModel(
                id: 'recovered-user-42',
                email: 'recuperado@casatibet.org.mx',
              );
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'recuperado@casatibet.org.mx',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      // AUTH-01: HTTP session generation bumped, old auth repo state reset, new token installed.
      expect(http.authEpoch, greaterThan(initialEpoch));
      expect(http.accessToken, 'recovered-access-token');
      expect(fakeAuthRepo.resetAuthStateCalls, 1);
      expect(fakeAuthRepo.initializeUserCalls, 1);

      // PUSH-01: Old account push token revoked and recovered account registered.
      expect(meFetches, greaterThanOrEqualTo(1));
      expect(pushApi.events, [
        'secret_revoke:device-fcm-token-12345:secret-old-user',
        'register:device-fcm-token-12345',
      ]);
      expect(
        prefs.getString(PushTokenRegistrar.registeredUserIdKey),
        'recovered-user-42',
      );
    },
  );

  testWidgets(
    'FAV-01: EmailLinkSheet recovery with unsynced pending favorites on account A does not leak or overwrite account B',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.userId: 'anon-account-a',
        SharedPreferenceConstants.serverUserId: 'anon-account-a',
        // Legacy unscoped pending favorites from account A on disk.
        SharedPreferenceConstants.favorites:
            '[{"id":"ephemeral-fav-a","title":"Ephemeral A","type":"track","timestamp":100}]',
        SharedPreferenceConstants.favoritesPendingSync: true,
        FavoritesRepositoryImpl.pendingAddedKey:
            '{"ephemeral-fav-a":{"id":"ephemeral-fav-a","title":"Ephemeral A","type":"track","timestamp":100}}',
        FavoritesRepositoryImpl.stateVersionKey: 3,
      });
      final prefs = await SharedPreferences.getInstance();

      final mockHttp = _MockHttpApiService();
      var currentToken = 'old-anon-token';
      var epoch = 0;
      when(() => mockHttp.authEpoch).thenAnswer((_) => epoch);
      when(() => mockHttp.accessToken).thenAnswer((_) => currentToken);
      when(() => mockHttp.replaceSessionAuthHeader(any())).thenAnswer((inv) {
        epoch++;
        currentToken = (inv.positionalArguments.single as String?) ?? '';
      });

      final postedFavoritesForB = <Object?>[];
      when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
        _,
      ) async {
        if (currentToken == 'recovered-b-token') {
          return {
            'stateVersion': 9,
            'results': [
              {
                'id': 'recovered-b-fav',
                'type': 'track',
                'timestamp': 500,
                'title': 'Recovered B',
                'subtitle': '',
                'path': '/tracks/recovered-b-fav',
              },
            ],
          };
        }
        return {'stateVersion': 3, 'results': <Object>[]};
      });
      when(
        () => mockHttp.postRequest(
          HTTPConstants.favorites,
          body: any(named: 'body'),
        ),
      ).thenAnswer((inv) async {
        if (currentToken == 'recovered-b-token') {
          postedFavoritesForB.add(inv.namedArguments[#body]);
          return {'stateVersion': 10};
        }
        throw const NetworkConnectionError();
      });

      final fakeAuthRepo = _SpyAuthRepository();
      final pushApi = _SpyPushTokenApiClient();
      final pushRegistrar = PushTokenRegistrar(
        apiClient: pushApi,
        prefs: prefs,
        getFcmToken: () async => 'device-fcm-token-12345',
        getPlatform: () => 'ios',
        getAppVersion: () async => '4.2.0',
        isPushEnabled: () => true,
      );
      final fakeClient = _FakeEmailLinkClient()
        ..confirmResult = const EmailLinkConfirmResult(
          reloadState: true,
          email: 'b@example.com',
          accessToken: 'recovered-b-token',
          refreshToken: 'recovered-b-refresh',
        );

      const secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(secureStorageChannel, null),
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpApiServiceProvider.overrideWithValue(mockHttp),
          authRepositorySyncProvider.overrideWithValue(fakeAuthRepo),
          emailLinkClientProvider.overrideWithValue(fakeClient),
          pushTokenRegistrarProvider.overrideWithValue(pushRegistrar),
          meProvider.overrideWith((_) async {
            if (currentToken == 'recovered-b-token') {
              return const MeModel(id: 'account-b', email: 'b@example.com');
            }
            return const MeModel(id: 'anon-account-a');
          }),
        ],
      );
      addTearDown(container.dispose);

      // Load account A's favorites first (unsynced pending local change).
      await container.read(meProvider.future);
      await container.read(favoritesNotifierProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'b@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      // Wait for recovered account B's favorites rebuild & server fetch.
      await container.read(favoritesNotifierProvider.future);
      await tester.pumpAndSettle();

      // Account A's pending favorite MUST NEVER be posted to Account B!
      expect(postedFavoritesForB, isEmpty);
      final recoveredFavorites = container.read(favoritesNotifierProvider).value!;
      expect(recoveredFavorites.map((f) => f.id).toList(), ['recovered-b-fav']);
    },
  );

  testWidgets(
    'FAV-01: when meProvider fails after EmailLinkSheet rotates credentials, favorites remain paused and empty until /me succeeds',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.userId: 'anon-account-a',
        SharedPreferenceConstants.serverUserId: 'anon-account-a',
        SharedPreferenceConstants.favorites:
            '[{"id":"fav-account-a","title":"Fav A","type":"track","timestamp":100}]',
      });
      final prefs = await SharedPreferences.getInstance();

      final mockHttp = _MockHttpApiService();
      var currentToken = 'old-anon-token';
      var epoch = 0;
      when(() => mockHttp.authEpoch).thenAnswer((_) => epoch);
      when(() => mockHttp.accessToken).thenAnswer((_) => currentToken);
      when(() => mockHttp.replaceSessionAuthHeader(any())).thenAnswer((inv) {
        epoch++;
        currentToken = (inv.positionalArguments.single as String?) ?? '';
      });

      final postedFavoritesForB = <Object?>[];
      when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
        _,
      ) async {
        if (currentToken == 'recovered-b-token') {
          return {
            'stateVersion': 5,
            'results': [
              {
                'id': 'fav-account-b',
                'type': 'track',
                'timestamp': 900,
                'title': 'Fav B',
                'subtitle': '',
                'path': '/tracks/fav-account-b',
              },
            ],
          };
        }
        return {
          'stateVersion': 1,
          'results': [
            {
              'id': 'fav-account-a',
              'type': 'track',
              'timestamp': 100,
              'title': 'Fav A',
              'subtitle': '',
              'path': '/tracks/fav-account-a',
            },
          ],
        };
      });
      when(
        () => mockHttp.postRequest(
          HTTPConstants.favorites,
          body: any(named: 'body'),
        ),
      ).thenAnswer((inv) async {
        if (currentToken == 'recovered-b-token') {
          postedFavoritesForB.add(inv.namedArguments[#body]);
        }
        return {'stateVersion': 6};
      });

      final fakeAuthRepo = _SpyAuthRepository();
      final pushRegistrar = PushTokenRegistrar(
        apiClient: _SpyPushTokenApiClient(),
        prefs: prefs,
        getFcmToken: () async => 'device-fcm-token',
        getPlatform: () => 'ios',
        getAppVersion: () async => '4.2.0',
        isPushEnabled: () => true,
      );
      final fakeClient = _FakeEmailLinkClient()
        ..confirmResult = const EmailLinkConfirmResult(
          reloadState: true,
          email: 'b@example.com',
          accessToken: 'recovered-b-token',
          refreshToken: 'recovered-b-refresh',
        );

      const secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(secureStorageChannel, null),
      );

      var failMeAfterRotate = true;
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpApiServiceProvider.overrideWithValue(mockHttp),
          authRepositorySyncProvider.overrideWithValue(fakeAuthRepo),
          emailLinkClientProvider.overrideWithValue(fakeClient),
          pushTokenRegistrarProvider.overrideWithValue(pushRegistrar),
          meProvider.overrideWith((_) async {
            if (currentToken == 'recovered-b-token') {
              if (failMeAfterRotate) {
                throw const NetworkConnectionError();
              }
              return const MeModel(id: 'account-b', email: 'b@example.com');
            }
            return const MeModel(id: 'anon-account-a');
          }),
        ],
      );
      addTearDown(container.dispose);

      // Account A loads its favorites into memory.
      await container.read(meProvider.future);
      await container.read(favoritesNotifierProvider.future);
      expect(
        container.read(favoritesNotifierProvider).value!.map((f) => f.id),
        ['fav-account-a'],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'b@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      // Credentials rotated to Account B, but /me failed!
      // Account A's favorites MUST be cleared & paused (NOT visible/active under Account B's token).
      final notifier = container.read(favoritesNotifierProvider.notifier);
      expect(notifier.isPausedForSessionRecovery, isTrue);
      expect(container.read(favoritesNotifierProvider).value, isEmpty);

      // Attempting refresh/sync while paused MUST remain a no-op.
      await notifier.refreshFromServer();
      await notifier.syncWithServer(allowEmpty: true);
      expect(container.read(favoritesNotifierProvider).value, isEmpty);
      expect(postedFavoritesForB, isEmpty);

      // Once /me finally succeeds for Account B, favorites automatically reload for Account B!
      failMeAfterRotate = false;
      container.invalidate(meProvider);
      await container.read(meProvider.future);
      await container.read(favoritesNotifierProvider.future);
      await tester.pumpAndSettle();

      expect(
        container.read(favoritesNotifierProvider).value!.map((f) => f.id),
        ['fav-account-b'],
      );
      expect(postedFavoritesForB, isEmpty);
    },
  );

  testWidgets(
    'PAY-02: EmailLinkSheet recovery while getOfferings is in flight immediately invalidates store identity and aborts purchase before /me completes',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.userId: 'account-a',
        SharedPreferenceConstants.serverUserId: 'account-a',
      });
      final prefs = await SharedPreferences.getInstance();
      final http = HttpApiService.internal()..setAuthHeader('token-account-a');

      var isConfigured = false;
      var purchaseSdkCalls = 0;
      var logOutSdkCalls = 0;
      final offeringsStarted = Completer<void>();
      final offeringsCompleter = Completer<Offerings>();
      final meAfterRotateCompleter = Completer<MeModel>();

      const storeProduct = StoreProduct(
        'app.intronauts.membership.monthly',
        'Acceso completo mensual',
        'Mensual',
        149.0,
        '\$149 MXN',
        'MXN',
      );
      const monthlyPackage = Package(
        '\$rc_monthly',
        PackageType.monthly,
        storeProduct,
        PresentedOfferingContext('default', null, null),
      );
      const offering = Offering(
        'default',
        'Default offering',
        <String, Object>{},
        <Package>[monthlyPackage],
        monthly: monthlyPackage,
      );
      const offerings = Offerings(
        <String, Offering>{'default': offering},
        current: offering,
      );
      const monthlyProduct = SubscriptionProduct(
        id: 'monthly',
        code: 'intronauts_monthly',
        title: 'Mensual',
        description: 'Acceso completo mes a mes',
        billingPeriod: 'monthly',
        storeProductId: 'app.intronauts.membership.monthly',
        displayPrice: '\$149 MXN / mes',
        currency: 'MXN',
      );

      final rcClient = RevenueCatPurchaseClient(
        brand: AppBrand.intronauts,
        iosApiKey: 'appl_test_key',
        platform: TargetPlatform.iOS,
        isWeb: false,
        httpSessionEpochProvider: () => http.authEpoch,
        isConfiguredCheck: () async => isConfigured,
        configureSdk: (_) async => isConfigured = true,
        logInSdk: (_) async {},
        logOutSdk: () async => logOutSdkCalls++,
        getOfferingsSdk: () {
          if (!offeringsStarted.isCompleted) offeringsStarted.complete();
          return offeringsCompleter.future;
        },
        purchaseSdk: (_) async => purchaseSdkCalls++,
      );

      // Account A verifies its store identity and starts a purchase whose getOfferings hangs.
      await rcClient.configure(appUserId: 'account-a');
      expect(rcClient.isIdentityVerifiedFor('account-a'), isTrue);

      final inFlightPurchase = rcClient.purchaseProduct(monthlyProduct);
      await offeringsStarted.future;

      final fakeClient = _FakeEmailLinkClient()
        ..confirmResult = const EmailLinkConfirmResult(
          reloadState: true,
          email: 'b@example.com',
          accessToken: 'token-account-b',
          refreshToken: 'refresh-account-b',
        );

      const secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(secureStorageChannel, null),
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpApiServiceProvider.overrideWithValue(http),
          authRepositorySyncProvider.overrideWithValue(_SpyAuthRepository()),
          emailLinkClientProvider.overrideWithValue(fakeClient),
          pushTokenRegistrarProvider.overrideWithValue(
            PushTokenRegistrar(
              apiClient: _SpyPushTokenApiClient(),
              prefs: prefs,
              getFcmToken: () async => 'fcm-tok',
              getPlatform: () => 'ios',
              getAppVersion: () async => '4.2.0',
              isPushEnabled: () => true,
            ),
          ),
          favoritesNotifierProvider.overrideWith(_NoopFavoritesNotifier.new),
          subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
          subscriptionPurchaseClientProvider.overrideWithValue(rcClient),
          meProvider.overrideWith((_) {
            if (http.accessToken == 'token-account-b') {
              // Hold /me in flight to prove invalidation happens BEFORE /me completes!
              return meAfterRotateCompleter.future;
            }
            return Future.value(const MeModel(id: 'account-a'));
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'b@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      // Pump microtasks so HTTP credentials rotate while /me is still pending!
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(http.accessToken, 'token-account-b');
      expect(rcClient.isIdentityVerified, isFalse);

      // Release in-flight getOfferings BEFORE /me even completes -> purchase MUST abort cleanly!
      offeringsCompleter.complete(offerings);
      final outcome = await inFlightPurchase;

      expect(
        outcome,
        const PurchaseOutcome.failed('store_identity_unverified'),
      );
      expect(purchaseSdkCalls, 0);
      expect(logOutSdkCalls, greaterThanOrEqualTo(1));

      // Complete /me cleanly to finish sheet teardown.
      meAfterRotateCompleter.complete(
        const MeModel(id: 'account-b', email: 'b@example.com'),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'PAY-02: new purchaseSelected and restorePurchases after EmailLinkSheet credential rotation while /me is still pending return session_updating/false and never configure or charge RevenueCat for old user',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.userId: 'account-a',
        SharedPreferenceConstants.serverUserId: 'account-a',
      });
      final prefs = await SharedPreferences.getInstance();

      final mockHttp = _MockHttpApiService();
      var httpEpoch = 1;
      String? currentToken = 'token-account-a';
      when(() => mockHttp.authEpoch).thenAnswer((_) => httpEpoch);
      when(() => mockHttp.accessToken).thenAnswer((_) => currentToken);
      when(() => mockHttp.replaceSessionAuthHeader(any())).thenAnswer((inv) {
        httpEpoch++;
        currentToken = inv.positionalArguments.first as String?;
      });
      when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
          .thenAnswer(
        (_) async => {
          'appUserId': currentToken == 'token-account-b'
              ? 'account-b'
              : 'account-a',
          'isEntitled': false,
          'status': 'inactive',
          'provider': 'revenuecat',
        },
      );
      when(() => mockHttp.getRequest(HTTPConstants.billingProducts))
          .thenAnswer(
        (_) async => {
          'products': [
            {
              'id': 'monthly',
              'code': 'intronauts_monthly',
              'title': 'Mensual',
              'description': 'Acceso completo mensual',
              'billingPeriod': 'monthly',
              'storeProductId': 'app.intronauts.membership.monthly',
              'displayPrice': '\$149 MXN / mes',
              'currency': 'MXN',
            },
          ],
        },
      );

      var isConfigured = false;
      final logInUsers = <String>[];
      var purchaseSdkCalls = 0;
      var restoreSdkCalls = 0;
      final meAfterRotateCompleter = Completer<MeModel>();

      const storeProduct = StoreProduct(
        'app.intronauts.membership.monthly',
        'Acceso completo mensual',
        'Mensual',
        149.0,
        '\$149 MXN',
        'MXN',
      );
      const monthlyPackage = Package(
        '\$rc_monthly',
        PackageType.monthly,
        storeProduct,
        PresentedOfferingContext('default', null, null),
      );
      const offering = Offering(
        'default',
        'Default offering',
        <String, Object>{},
        <Package>[monthlyPackage],
        monthly: monthlyPackage,
      );
      const offerings = Offerings(
        <String, Offering>{'default': offering},
        current: offering,
      );

      final rcClient = RevenueCatPurchaseClient(
        brand: AppBrand.intronauts,
        iosApiKey: 'appl_test_key',
        platform: TargetPlatform.iOS,
        isWeb: false,
        httpSessionEpochProvider: () => httpEpoch,
        isConfiguredCheck: () async => isConfigured,
        configureSdk: (_) async => isConfigured = true,
        logInSdk: (userId) async => logInUsers.add(userId),
        logOutSdk: () async {},
        getOfferingsSdk: () async => offerings,
        purchaseSdk: (_) async => purchaseSdkCalls++,
        restoreHasActiveEntitlementsSdk: () async {
          restoreSdkCalls++;
          return false;
        },
      );

      final fakeClient = _FakeEmailLinkClient()
        ..confirmResult = const EmailLinkConfirmResult(
          reloadState: true,
          email: 'b@example.com',
          accessToken: 'token-account-b',
          refreshToken: 'refresh-account-b',
        );

      const secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(secureStorageChannel, null),
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpApiServiceProvider.overrideWithValue(mockHttp),
          authRepositorySyncProvider.overrideWithValue(_SpyAuthRepository()),
          emailLinkClientProvider.overrideWithValue(fakeClient),
          pushTokenRegistrarProvider.overrideWithValue(
            PushTokenRegistrar(
              apiClient: _SpyPushTokenApiClient(),
              prefs: prefs,
              getFcmToken: () async => 'fcm-tok',
              getPlatform: () => 'ios',
              getAppVersion: () async => '4.2.0',
              isPushEnabled: () => true,
            ),
          ),
          favoritesNotifierProvider.overrideWith(_NoopFavoritesNotifier.new),
          subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
          subscriptionPurchaseClientProvider.overrideWithValue(rcClient),
          meProvider.overrideWith((_) {
            if (currentToken == 'token-account-b') {
              return meAfterRotateCompleter.future;
            }
            return Future.value(const MeModel(id: 'account-a'));
          }),
        ],
      );
      addTearDown(container.dispose);

      // Account A loads /me and SubscriptionNotifier (RevenueCat configured for account-a).
      container.listen(subscriptionProvider, (_, _) {});
      await container.read(meProvider.future);
      await container.read(subscriptionProvider.future);
      expect(logInUsers, ['account-a']);
      logInUsers.clear();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'b@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      // Pump microtasks so HTTP credentials rotate while /me is still pending!
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(currentToken, 'token-account-b');
      expect(httpEpoch, 2);
      // Cached meProvider still holds 'account-a' while the new /me is pending!
      expect(container.read(meProvider).value?.id, 'account-a');

      final subNotifier = container.read(subscriptionProvider.notifier);
      expect(subNotifier.isPausedForSessionRotation, isTrue);

      // Initiate a brand-new purchase & restore AFTER rotation while /me is pending.
      final purchaseOutcome = await subNotifier.purchaseSelected();
      final restoreOutcome = await subNotifier.restorePurchases();

      expect(
        purchaseOutcome,
        const PurchaseOutcome.failed('session_updating'),
      );
      expect(restoreOutcome, isFalse);
      // RevenueCat must NEVER be re-configured for stale 'account-a' or charged!
      expect(logInUsers, isEmpty);
      expect(purchaseSdkCalls, 0);
      expect(restoreSdkCalls, 0);

      // Once /me resolves for account-b, the pause clears automatically and configures account-b.
      meAfterRotateCompleter.complete(
        const MeModel(id: 'account-b', email: 'b@example.com'),
      );
      await tester.pumpAndSettle();
      await container.read(subscriptionProvider.future);

      expect(
        container.read(subscriptionProvider.notifier).isPausedForSessionRotation,
        isFalse,
      );
      expect(logInUsers, ['account-b']);
    },
  );
}

class _MockHttpApiService extends Mock implements HttpApiService {}

class _SpyAuthRepository extends AuthRepository {
  int resetAuthStateCalls = 0;
  int initializeUserCalls = 0;

  @override
  User? get currentUser => null;

  @override
  Future<String> getToken() async => 'recovered-access-token';

  @override
  String? getUserEmail() => null;

  @override
  Future<void> initializeUser() async {
    initializeUserCalls++;
  }

  @override
  Future<bool> isLoggedIn() async => true;

  @override
  Future<void> migrateEmailToStorage() async {}

  @override
  Future<void> requestOtp(String email) async {}

  @override
  void resetAuthState() {
    resetAuthStateCalls++;
  }

  @override
  Future<void> signInAnonymously() async {}

  @override
  Future<bool> signOut() async => true;

  @override
  Future<void> signOutLocally() async {}

  @override
  Future<bool> verifyOtp(String email, String otp) async => true;
}

class _SpyPushTokenApiClient implements PushTokenApiClient {
  final events = <String>[];

  @override
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) async {
    events.add('register:$token');
    return {
      'token': {'brandId': 'brand-1', 'token': token},
      'revocationSecret': 'secret-new-user',
    };
  }

  @override
  Future<void> revokeTokenAuthenticated({required String token}) async {
    events.add('auth_revoke:$token');
  }

  @override
  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  }) async {
    events.add('secret_revoke:$token:$revocationSecret');
  }
}

class _NoopFavoritesNotifier extends FavoritesNotifier {
  @override
  Future<List<FavoriteItem>> build() async => const [];

  @override
  void pauseForSessionRecovery() {}
}
