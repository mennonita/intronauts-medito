import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/views/donation/contextual_donation_screen.dart';

class _FixedFeaturesNotifier extends FeaturesNotifier {
  _FixedFeaturesNotifier(this._features);
  final CommunityFeatures _features;

  @override
  CommunityFeatures build() => _features;
}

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
}
