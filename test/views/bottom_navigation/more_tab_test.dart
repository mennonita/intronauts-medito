import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/views/bottom_navigation/bottom_navigation_bar_view.dart';
import 'package:medito/views/bottom_navigation/widgets/medito_nav_bar.dart';
import 'package:medito/views/bottom_navigation/widgets/medito_sidebar.dart';
import 'package:medito/views/donation/contextual_donation_screen.dart';
import 'package:medito/views/dream_yoga/dream_yoga_hub_screen.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/views/more/more_tab_view.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/settings/help_contact_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../community/fake_community_repository.dart';

class _StaticFeaturesNotifier extends FeaturesNotifier {
  _StaticFeaturesNotifier(this._features);
  final CommunityFeatures _features;

  @override
  CommunityFeatures build() => _features;
}

void main() {
  testWidgets(
    'BottomNavigationBarView muestra 5 pestañas en barra móvil y navega a «Más»',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final communityRepo = FakeCommunityRepository()
        ..features = const CommunityFeatures(
          texts: true,
          sanghas: true,
          feed: true,
          donationUrl: 'https://casatibet.org.mx/apoyo',
        );

      await tester.pumpWidget(
        PreviewShell(
          prefs: const {},
          overrides: [
            communityRepositoryProvider.overrideWithValue(communityRepo),
            featuresProvider.overrideWith(
              () => _StaticFeaturesNotifier(communityRepo.features),
            ),
            meProvider.overrideWith(
              (ref) async => const MeModel(
                id: 'u-1',
                verifiedEmail: 'practica@casatibet.org.mx',
              ),
            ),
          ],
          child: const BottomNavigationBarView(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      final navBar = tester.widget<MeditoNavBar>(find.byType(MeditoNavBar));
      expect(navBar.items.length, 5);
      expect(navBar.items.last.label, 'More');

      await tester.tap(find.text('More').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const ValueKey('more_tab_view')), findsOneWidget);
      expect(find.byKey(const ValueKey('more_entry_sadhanas')), findsOneWidget);
      expect(find.byKey(const ValueKey('more_entry_sanghas')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('more_entry_email_link')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('more_entry_donation')), findsOneWidget);
      expect(find.byKey(const ValueKey('more_entry_help')), findsOneWidget);
      expect(find.byKey(const ValueKey('more_entry_policies')), findsOneWidget);
      expect(find.byKey(const ValueKey('more_entry_settings')), findsOneWidget);
    },
  );

  testWidgets('MeditoSidebar también muestra las 5 pestañas en pantallas anchas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      PreviewShell(
        prefs: const {},
        overrides: [
          featuresProvider.overrideWith(
            () => _StaticFeaturesNotifier(CommunityFeatures.none),
          ),
          meProvider.overrideWith((ref) async => const MeModel(id: 'u-1')),
        ],
        child: const BottomNavigationBarView(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));

    final sidebar = tester.widget<MeditoSidebar>(find.byType(MeditoSidebar));
    expect(sidebar.items.length, 5);
    expect(sidebar.items.last.label, 'More');
  });

  testWidgets('MoreTabView navega a Ayuda, Privacidad y Donativos voluntarios', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          featuresProvider.overrideWith(
            () => _StaticFeaturesNotifier(
              const CommunityFeatures(
                texts: true,
                sanghas: true,
                donationUrl: 'https://casatibet.org.mx/apoyo',
              ),
            ),
          ),
          meProvider.overrideWith((ref) async => const MeModel(id: 'u-1')),
          publicPoliciesFetcherProvider.overrideWithValue(
            (_) async => const PublicPoliciesPayload(
              privacy: PublicPolicyDocument(
                kind: 'privacy',
                title: 'Aviso de privacidad',
                body: 'Texto de privacidad.',
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MoreTabView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Más'), findsOneWidget);

    // Abrir Donativos voluntarios
    await tester.tap(find.byKey(const ValueKey('more_entry_donation')));
    await tester.pumpAndSettle();
    expect(find.byType(ContextualDonationScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(ContextualDonationScreen))).pop();
    await tester.pumpAndSettle();

    // Abrir Ayuda y contacto
    await tester.ensureVisible(find.byKey(const ValueKey('more_entry_help')));
    await tester.tap(find.byKey(const ValueKey('more_entry_help')));
    await tester.pumpAndSettle();
    expect(find.byType(HelpContactScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(HelpContactScreen))).pop();
    await tester.pumpAndSettle();

    // Abrir Privacidad y términos
    await tester.ensureVisible(
      find.byKey(const ValueKey('more_entry_policies')),
    );
    await tester.tap(find.byKey(const ValueKey('more_entry_policies')));
    await tester.pumpAndSettle();
    expect(find.byType(PolicyViewerScreen), findsOneWidget);
  });

  testWidgets(
    'MoreTabView oculta more_entry_dream_yoga cuando features.dreamYoga es false y lo muestra cuando es true',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      // Caso 1: dreamYoga deshabilitado -> oculto.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('more_scope_dy_off'),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            featuresProvider.overrideWith(
              () => _StaticFeaturesNotifier(
                const CommunityFeatures(texts: true, dreamYoga: false),
              ),
            ),
            meProvider.overrideWith((ref) async => const MeModel(id: 'u-1')),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MoreTabView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('more_entry_dream_yoga')), findsNothing);

      // Caso 2: dreamYoga habilitado -> visible y navega a DreamYogaHubScreen.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('more_scope_dy_on'),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            featuresProvider.overrideWith(
              () => _StaticFeaturesNotifier(
                const CommunityFeatures(texts: true, dreamYoga: true),
              ),
            ),
            meProvider.overrideWith((ref) async => const MeModel(id: 'u-1')),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MoreTabView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('more_entry_dream_yoga')),
        findsOneWidget,
      );
      expect(find.text('Yoga de los Sueños'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('more_entry_dream_yoga')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DreamYogaHubScreen), findsOneWidget);
    },
  );
}
