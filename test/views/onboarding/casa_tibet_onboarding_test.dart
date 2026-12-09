import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/views/onboarding/casa_tibet_onboarding_pages.dart';
import 'package:medito/views/onboarding/onboarding_pager_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'OnboardingPagerScreen muestra los 3 pasos serenos de Casa Tíbet cuando la marca es casaTibet',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var reminderRequested = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OnboardingPagerScreen(
              brandOverride: AppBrand.casaTibet,
              onRequestReminderPermission: () async {
                reminderRequested = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Paso 1: Bienvenida contemplativa a la práctica y a la sangha.
      expect(find.byType(CasaTibetOnboardingPages), findsOneWidget);
      expect(
        find.byKey(const ValueKey('casa_tibet_onboarding_step_1')),
        findsOneWidget,
      );
      expect(find.text('Bienvenido a Casa Tíbet'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('casa_tibet_onboarding_next_1')),
      );
      await tester.pumpAndSettle();

      // Paso 2: Herramientas abiertas (temporizador, calendario y sadhanas).
      expect(
        find.byKey(const ValueKey('casa_tibet_onboarding_step_2')),
        findsOneWidget,
      );
      expect(find.text('Temporizador contemplativo'), findsOneWidget);
      expect(find.text('Calendario de enseñanzas'), findsOneWidget);
      expect(find.text('Sadhanas y textos'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('casa_tibet_onboarding_next_2')),
      );
      await tester.pumpAndSettle();

      // Paso 3: Permiso opcional de recordatorio.
      expect(
        find.byKey(const ValueKey('casa_tibet_onboarding_step_3')),
        findsOneWidget,
      );
      expect(find.text('Recordatorios opcionales'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('casa_tibet_onboarding_enable_reminders')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('casa_tibet_onboarding_skip_reminders')),
        findsOneWidget,
      );
      expect(reminderRequested, isFalse);
    },
  );

  testWidgets('CasaTibetOnboardingPages invoca permiso de recordatorio y completa', (
    tester,
  ) async {
    var requested = false;
    var completed = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CasaTibetOnboardingPages(
            onRequestReminderPermission: () async {
              requested = true;
            },
            onComplete: () {
              completed = true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('casa_tibet_onboarding_next_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('casa_tibet_onboarding_next_2')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('casa_tibet_onboarding_enable_reminders')),
    );
    await tester.pumpAndSettle();

    expect(requested, isTrue);
    expect(completed, isTrue);
  });
}
