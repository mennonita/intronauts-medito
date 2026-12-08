import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';

void main() {
  test('resolvePublicPoliciesUri resuelve /public/policies?format=json sobre el origen de API', () {
    final uri = resolvePublicPoliciesUri(
      baseUrl: 'https://api.casatibet.org.mx/medito/v1/',
      locale: 'es-MX',
    );
    expect(uri, isNotNull);
    expect(uri!.scheme, 'https');
    expect(uri.host, 'api.casatibet.org.mx');
    expect(uri.path, '/public/policies');
    expect(uri.queryParameters['format'], 'json');
    expect(uri.queryParameters['locale'], 'es-MX');
  });

  testWidgets(
    'PolicyViewerScreen renderiza Privacidad y Términos desde JSON de /public/policies con tipografía >= 18pt',
    (tester) async {
      String? requestedLocale;
      final sampleJson = <String, dynamic>{
        'privacy': {
          'kind': 'privacy',
          'version': 3,
          'locale': 'es-MX',
          'title': 'Aviso de Privacidad Casa Tíbet',
          'body': 'Protegemos tus datos personales y registros contemplativos.',
          'publishedAt': '2026-12-01T00:00:00Z',
        },
        'terms': {
          'kind': 'terms',
          'version': 2,
          'locale': 'es-MX',
          'title': 'Términos y Condiciones Casa Tíbet',
          'body': 'Uso respetuoso de la comunidad y herramientas abiertas.',
          'publishedAt': '2026-12-01T00:00:00Z',
        },
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicPoliciesFetcherProvider.overrideWithValue((locale) async {
              requestedLocale = locale;
              return PublicPoliciesPayload.fromJson(sampleJson);
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PolicyViewerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedLocale, 'es-MX');
      expect(find.text('Aviso de Privacidad Casa Tíbet'), findsOneWidget);
      expect(
        find.text(
          'Protegemos tus datos personales y registros contemplativos.',
        ),
        findsOneWidget,
      );
      expect(find.text('Versión 3'), findsOneWidget);

      final bodyWidget = tester.widget<SelectableText>(
        find.byKey(const ValueKey('policy_document_body')),
      );
      expect(bodyWidget.style?.fontSize, greaterThanOrEqualTo(18));

      // Cambiar a Términos.
      await tester.tap(find.text('Términos'));
      await tester.pumpAndSettle();

      expect(find.text('Términos y Condiciones Casa Tíbet'), findsOneWidget);
      expect(
        find.text('Uso respetuoso de la comunidad y herramientas abiertas.'),
        findsOneWidget,
      );
      expect(find.text('Versión 2'), findsOneWidget);
    },
  );

  testWidgets('PolicyViewerScreen muestra respaldo local si la red falla', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicPoliciesFetcherProvider.overrideWithValue(
            (_) async => throw Exception('offline'),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PolicyViewerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('policy_offline_banner')), findsOneWidget);
    expect(find.text('Aviso de privacidad'), findsOneWidget);
    expect(find.byKey(const ValueKey('policy_retry_button')), findsOneWidget);
  });
}
