import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/views/account/email_link_sheet.dart';
import 'package:medito/views/account/paused_membership_screen.dart';
import 'package:medito/views/social/social_gate.dart';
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
}
