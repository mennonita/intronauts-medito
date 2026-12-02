import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/views/splash_welcome_layout.dart';

void main() {
  test('BRAND acepta las formas de escribir Casa Tíbet', () {
    for (final raw in ['casa_tibet', 'casa-tibet', 'Casa Tíbet', 'CT']) {
      expect(appBrandFromDefine(raw), AppBrand.casaTibet, reason: raw);
    }
    expect(appBrandFromDefine(''), AppBrand.intronauts);
    expect(appBrandFromDefine('intronauts'), AppBrand.intronauts);
  });

  test('el nombre sale de la marca y APP_NAME lo reemplaza', () {
    expect(
      brandAppName(brand: AppBrand.casaTibet, appNameOverride: ''),
      'Casa Tíbet',
    );
    expect(
      brandAppName(brand: AppBrand.intronauts, appNameOverride: ''),
      'Intronauts',
    );
    expect(
      brandAppName(brand: AppBrand.casaTibet, appNameOverride: 'Otra'),
      'Otra',
    );
  });

  test('brandCopy cambia Intronauts por la marca', () {
    expect(
      brandCopy('Bienvenido a Intronauts.', appName: 'Casa Tíbet'),
      'Bienvenido a Casa Tíbet.',
    );
    expect(brandCopy('INTRONAUTS', appName: 'Casa Tíbet'), 'CASA TÍBET');
    expect(
      brandCopy('Bienvenido a Intronauts.', appName: 'Intronauts'),
      'Bienvenido a Intronauts.',
    );
  });

  Future<void> pumpWelcome(WidgetTester tester, AppBrand brand) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SplashWelcomeLayout(
            showAccountButtons: false,
            isSigningIn: false,
            onGetStarted: () {},
            onSignIn: () {},
            brand: brand,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('la bienvenida de Casa Tíbet no muestra a Intronauts', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('es'));
    await pumpWelcome(tester, AppBrand.casaTibet);
    expect(find.text('Intronauts'), findsNothing);
    expect(find.text(brandAppName(brand: AppBrand.casaTibet)), findsOneWidget);
    expect(find.text(l10n.splashSubtitle), findsNothing);
  });

  testWidgets('la bienvenida de Intronauts no cambia', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('es'));
    await pumpWelcome(tester, AppBrand.intronauts);
    expect(find.text(brandAppName(brand: AppBrand.intronauts)), findsOneWidget);
    expect(find.text(l10n.splashSubtitle), findsOneWidget);
  });
}
