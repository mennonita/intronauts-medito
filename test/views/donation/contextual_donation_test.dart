import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/events/donation/donation_page_model.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/models/stripe/payment_config_model.dart';
import 'package:medito/models/stripe/paywall_config_model.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/donation/donation_page_provider.dart';
import 'package:medito/providers/donation/end_screen_donation_experiment.dart';
import 'package:medito/providers/review_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/providers/stripe/payment_service_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/providers/timer/timer_content_provider.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/services/review_service.dart';
import 'package:medito/views/donation/contextual_donation_screen.dart';
import 'package:medito/views/donation/webview_donation_screen.dart';
import 'package:medito/views/end_screen/end_screen_view.dart';
import 'package:medito/views/end_screen/widgets/donation_widget.dart';
import 'package:medito/views/end_screen/widgets/inline_donation_pay.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedFeaturesNotifier extends FeaturesNotifier {
  _FixedFeaturesNotifier(this._features);
  final CommunityFeatures _features;

  @override
  CommunityFeatures build() => _features;
}

class _NoopStatsNotifier extends StatsNotifier {
  @override
  Future<LocalAllStats> build() async => LocalAllStats.empty();
}

class _NoopReviewService implements ReviewService {
  @override
  Future<void> checkAndRequestReview() async {}
}

const _dummyPaymentConfig = PaymentConfigModel(
  publishableKey: 'pk_test_should_never_load',
  merchantIdentifier: 'merchant.test',
  merchantName: 'Test',
  countryCode: 'MX',
  currencyCode: 'MXN',
  supportedNetworks: ['visa'],
  pricing: PaymentPricing(
    oneTime: [100],
    monthly: [50],
    yearly: [500],
    currency: 'MXN',
    country: 'MX',
    suggested: SuggestedPricing(oneTime: 100, monthly: 50, yearly: 500),
  ),
);

void main() {
  testWidgets(
    'ContextualDonationScreen muestra apoyo voluntario puro sin lenguaje de desbloqueo ni beneficios digitales',
    (tester) async {
      Uri? launchedUri;
      final targetUri = Uri.parse('https://casatibet.org.mx/dana');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            featuresProvider.overrideWith(
              () => _FixedFeaturesNotifier(
                CommunityFeatures(donationUrl: targetUri.toString()),
              ),
            ),
            externalUrlLauncherProvider.overrideWithValue((uri) async {
              launchedUri = uri;
              return true;
            }),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ContextualDonationScreen(
              donationUri: targetUri,
              brandNameOverride: 'Casa Tíbet',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Apoyo voluntario'), findsOneWidget);
      expect(find.text('Generosidad (dana)'), findsOneWidget);
      expect(find.textContaining('Casa Tíbet'), findsOneWidget);

      // Verificación estricta de cumplimiento: cero promesas de desbloqueo,
      // beneficios digitales, membresías, suscripciones o precios.
      final allText = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => (t.data ?? t.textSpan?.toPlainText() ?? '').toLowerCase())
          .join(' ');
      const forbiddenTerms = [
        'desbloquear',
        'unlock',
        'beneficios',
        'perk',
        'premium',
        'exclusivo',
        'membresía',
        'membership',
        'suscripción',
        'subscription',
        'acceso',
        'precio',
        'cuota',
        'mensualidad',
        'mxn',
        '\$',
      ];
      for (final term in forbiddenTerms) {
        expect(
          allText.contains(term),
          isFalse,
          reason: 'No debe aparecer "$term" en ContextualDonationScreen',
        );
      }

      // La URL externa solo se abre tras toque explícito.
      expect(launchedUri, isNull);
      await tester.tap(
        find.byKey(const ValueKey('contextual_donation_open_button')),
      );
      await tester.pumpAndSettle();
      expect(launchedUri, targetUri);
    },
  );

  testWidgets('ContextualDonationScreen sin URL configurada no muestra botón externo', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuresProvider.overrideWith(
            () => _FixedFeaturesNotifier(CommunityFeatures.none),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContextualDonationScreen(brandNameOverride: 'Casa Tíbet'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('contextual_donation_open_button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('contextual_donation_not_configured')),
      findsOneWidget,
    );
  });

  group('PAY-01: Casa Tíbet pure voluntary donation boundary', () {
    testWidgets(
      'handleDonationNavigation routes Casa Tíbet exclusively to ContextualDonationScreen without touching Stripe',
      (tester) async {
        var paymentConfigTouched = false;
        final targetUri = Uri.parse('https://casatibet.org.mx/dana');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              subscriptionBrandProvider.overrideWithValue(AppBrand.casaTibet),
              featuresProvider.overrideWith(
                () => _FixedFeaturesNotifier(
                  CommunityFeatures(donationUrl: targetUri.toString()),
                ),
              ),
              paymentConfigProvider.overrideWith((_) async {
                paymentConfigTouched = true;
                return _dummyPaymentConfig;
              }),
            ],
            child: MaterialApp(
              navigatorKey: navigatorKey,
              locale: const Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      key: const ValueKey('open_donation_route'),
                      onPressed: () => handleDonationNavigation(
                        context,
                        ref,
                        'settings',
                        brandOverride: AppBrand.casaTibet,
                        donationsEnabledOverride: true,
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('open_donation_route')));
        await tester.pumpAndSettle();

        expect(find.byType(ContextualDonationScreen), findsOneWidget);
        expect(find.byType(WebViewDonationScreen), findsNothing);
        expect(paymentConfigTouched, isFalse);
      },
    );

    testWidgets(
      'SettingsScreen on Casa Tíbet opens ContextualDonationScreen and hides shop / Stripe webview',
      (tester) async {
        var paymentConfigTouched = false;
        final targetUri = Uri.parse('https://casatibet.org.mx/dana');

        await tester.pumpWidget(
          PreviewShell(
            prefs: {...prefsDark, SharedPreferenceConstants.isLoggedIn: true},
            locale: const Locale('es'),
            overrides: [
              subscriptionBrandProvider.overrideWithValue(AppBrand.casaTibet),
              featuresProvider.overrideWith(
                () => _FixedFeaturesNotifier(
                  CommunityFeatures(donationUrl: targetUri.toString()),
                ),
              ),
              paymentConfigProvider.overrideWith((_) async {
                paymentConfigTouched = true;
                return _dummyPaymentConfig;
              }),
            ],
            child: const SettingsScreen(
              brandOverride: AppBrand.casaTibet,
              donationsEnabledOverride: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('es'));
        expect(find.text(l10n.shopTitle), findsNothing);

        final voluntaryTile = find.text(l10n.moreVoluntarySupportTitle);
        await tester.dragUntilVisible(
          voluntaryTile,
          find.byType(CustomScrollView),
          const Offset(0, -250),
        );
        await tester.ensureVisible(voluntaryTile);
        await tester.pumpAndSettle();
        await tester.tap(voluntaryTile, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(find.byType(ContextualDonationScreen), findsOneWidget);
        expect(find.byType(WebViewDonationScreen), findsNothing);
        expect(paymentConfigTouched, isFalse);
      },
    );

    testWidgets(
      'EndScreenView and DonationWidget hide monthly Stripe prompts on Casa Tíbet even when donationsEnabled and inline variant are set',
      (tester) async {
        var donationPageFetched = false;
        var paywallConfigFetched = false;
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.endScreenDonationAskVariant:
              EndScreenDonationExperiment.variantInline,
        });
        final prefs = await SharedPreferences.getInstance();

        // 1) Direct DonationWidget mount on Casa Tíbet renders nothing and never
        // fetches Stripe/paywall config.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              subscriptionBrandProvider.overrideWithValue(AppBrand.casaTibet),
              fetchDonationPageProvider.overrideWith((_) async {
                donationPageFetched = true;
                return const DonationPageModel(
                  title: 'Monthly Stripe',
                  text: 'Recurring',
                  buttons: [],
                );
              }),
              endScreenPaywallConfigProvider.overrideWith((_) async {
                paywallConfigFetched = true;
                return PaywallConfigModel.fromJson(const {
                  'currency_code': 'MXN',
                  'ladders': {
                    'monthly': [50, 100, 200],
                  },
                });
              }),
            ],
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: DonationWidget(brandOverride: AppBrand.casaTibet),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(InlineDonationPay), findsNothing);
        expect(find.text('Monthly Stripe'), findsNothing);
        expect(donationPageFetched, isFalse);
        expect(paywallConfigFetched, isFalse);

        // 2) EndScreenView on Casa Tíbet omits DonationWidget even with donationsEnabledOverride: true.
        final request = timerPlaybackRequest(
          mode: TimerMode.countdown,
          duration: const Duration(minutes: 10),
          filePath: '/tmp/timer.wav',
          title: 'Temporizador',
          runId: 'run-casa-tibet-1',
        );
        await tester.pumpWidget(
          PreviewShell(
            prefs: prefsDark,
            locale: const Locale('es'),
            overrides: [
              subscriptionBrandProvider.overrideWithValue(AppBrand.casaTibet),
              timerClosingTextProvider.overrideWith((_) async => null),
              statsProvider.overrideWith(_NoopStatsNotifier.new),
              reviewServiceProvider.overrideWithValue(_NoopReviewService()),
              fetchDonationPageProvider.overrideWith((_) async {
                donationPageFetched = true;
                return const DonationPageModel(
                  title: 'Monthly Stripe',
                  text: 'Recurring',
                  buttons: [],
                );
              }),
            ],
            child: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: EndScreenView(
                request: request,
                brandOverride: AppBrand.casaTibet,
                donationsEnabledOverride: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DonationWidget), findsNothing);
        expect(find.byType(InlineDonationPay), findsNothing);
        expect(donationPageFetched, isFalse);
      },
    );
  });
}
