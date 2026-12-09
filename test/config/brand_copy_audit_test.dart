import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/config/brand_firebase_options.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/l10n/app_localizations.dart';

void main() {
  group('resolveAppBrand', () {
    test('rechaza contradicciones entre BRAND y flavor nativo de otra marca', () {
      expect(
        () => resolveAppBrand(brandDefine: 'casa_tibet', flavor: 'intronautsDev'),
        throwsStateError,
      );
      expect(
        () => resolveAppBrand(brandDefine: 'intronauts', flavor: 'casaTibetProd'),
        throwsStateError,
      );
      expect(
        resolveAppBrand(brandDefine: 'casa_tibet', flavor: 'dev'),
        AppBrand.casaTibet,
      );
      expect(
        resolveAppBrand(brandDefine: 'casa_tibet', flavor: 'casaTibetDev'),
        AppBrand.casaTibet,
      );
    });

    test('deduce la marca desde el flavor nativo cuando BRAND está vacío', () {
      expect(
        resolveAppBrand(brandDefine: '', flavor: 'casaTibetDev'),
        AppBrand.casaTibet,
      );
      expect(
        resolveAppBrand(brandDefine: null, flavor: 'casaTibetProd'),
        AppBrand.casaTibet,
      );
      expect(
        resolveAppBrand(brandDefine: '', flavor: 'intronautsDev'),
        AppBrand.intronauts,
      );
      expect(
        resolveAppBrand(brandDefine: null, flavor: 'intronautsProd'),
        AppBrand.intronauts,
      );
      expect(
        resolveAppBrand(brandDefine: null, flavor: null),
        AppBrand.intronauts,
      );
    });
  });

  group('identificadores centralizados por marca', () {
    test('Casa Tíbet usa mx.casatibet.app y su App Group propio', () {
      expect(brandAppName(brand: AppBrand.casaTibet, appNameOverride: ''), 'Casa Tíbet');
      expect(brandBundleId(brand: AppBrand.casaTibet), 'mx.casatibet.app');
      expect(
        brandWidgetGroupId(brand: AppBrand.casaTibet),
        'group.mx.casatibet.app.widget',
      );
      expect(brandUrlScheme(brand: AppBrand.casaTibet), 'mx.casatibet.app');
      expect(brandHostName(brand: AppBrand.casaTibet), 'casatibet.org.mx');
      expect(brandFileSlug(brand: AppBrand.casaTibet), 'casa-tibet');
    });

    test('Intronauts usa app.intronauts.mobile y su App Group propio', () {
      expect(brandAppName(brand: AppBrand.intronauts, appNameOverride: ''), 'Intronauts');
      expect(brandBundleId(brand: AppBrand.intronauts), 'app.intronauts.mobile');
      expect(
        brandWidgetGroupId(brand: AppBrand.intronauts),
        'group.app.intronauts.mobile.widget',
      );
      expect(brandUrlScheme(brand: AppBrand.intronauts), 'app.intronauts.mobile');
      expect(brandHostName(brand: AppBrand.intronauts), 'intronauts.app');
      expect(brandFileSlug(brand: AppBrand.intronauts), 'intronauts');
    });
  });

  group('isDevFlavorName', () {
    test('identifica todos los flavors de desarrollo y excluye producción', () {
      for (final devFlavor in ['dev', 'casaTibetDev', 'intronautsDev']) {
        expect(isDevFlavorName(devFlavor), isTrue, reason: devFlavor);
      }
      for (final nonDevFlavor in [
        'prod',
        'casaTibetProd',
        'intronautsProd',
        '',
        null,
      ]) {
        expect(isDevFlavorName(nonDevFlavor), isFalse, reason: '$nonDevFlavor');
      }
    });
  });

  group('brandCopy', () {
    test('sustituye Intronauts y Medito conservando mayúsculas en Casa Tíbet', () {
      expect(
        brandCopy('Bienvenido a Intronauts.', appName: 'Casa Tíbet'),
        'Bienvenido a Casa Tíbet.',
      );
      expect(brandCopy('INTRONAUTS', appName: 'Casa Tíbet'), 'CASA TÍBET');
      expect(
        brandCopy(
          '"Medito me ayudó" - Meditador de Medito',
          appName: 'Casa Tíbet',
        ),
        '"Casa Tíbet me ayudó" - Meditador de Casa Tíbet',
      );
      expect(brandCopy('MEDITO', appName: 'Casa Tíbet'), 'CASA TÍBET');
    });

    test('sustituye Medito por Intronauts cuando la marca es Intronauts', () {
      expect(
        brandCopy('Medito depende de donaciones.', appName: 'Intronauts'),
        'Intronauts depende de donaciones.',
      );
      expect(brandCopy('MEDITO', appName: 'Intronauts'), 'INTRONAUTS');
    });

    test('no altera URLs, correos ni identificadores técnicos', () {
      const sample =
          'Visita https://meditofoundation.org o https://Medito.app/tracks, '
          'escribe a hello@meditofoundation.org, esquema org.meditofoundation '
          'y clave medito_user_id.';
      expect(brandCopy(sample, appName: 'Casa Tíbet'), sample);
    });
  });

  group('BrandFirebaseOptions', () {
    test('arranque sin credenciales ni bandera habilitada omite Firebase', () async {
      expect(
        await BrandFirebaseOptions.initializeIfConfigured(
          brand: AppBrand.casaTibet,
          enabled: false,
          mockMode: false,
        ),
        isFalse,
      );
      expect(
        BrandFirebaseOptions.currentPlatformFor(brand: AppBrand.casaTibet),
        isNull,
      );
    });

    test('arma opciones separadas por marca cuando existen credenciales', () {
      final casaOptions = BrandFirebaseOptions.currentPlatformFor(
        brand: AppBrand.casaTibet,
        apiKeyOverride: 'api-ct',
        appIdOverride: '1:111:ios:ct',
        messagingSenderIdOverride: '111',
        projectIdOverride: 'casa-tibet-prod',
      );
      expect(casaOptions, isNotNull);
      expect(casaOptions!.projectId, 'casa-tibet-prod');
      expect(casaOptions.iosBundleId, 'mx.casatibet.app');

      final intronautsOptions = BrandFirebaseOptions.currentPlatformFor(
        brand: AppBrand.intronauts,
        apiKeyOverride: 'api-in',
        appIdOverride: '1:222:ios:in',
        messagingSenderIdOverride: '222',
        projectIdOverride: 'intronauts-prod',
      );
      expect(intronautsOptions, isNotNull);
      expect(intronautsOptions!.projectId, 'intronauts-prod');
      expect(intronautsOptions.iosBundleId, 'app.intronauts.mobile');
    });
  });

  group('idiomas soportados (sin alemán)', () {
    test('AppLocalizations.supportedLocales solo incluye en y es', () {
      expect(
        AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
        {'en', 'es'},
      );
      expect(
        AppLocalizations.delegate.isSupported(const Locale('de')),
        isFalse,
      );
      expect(File('lib/l10n/app_de.arb').existsSync(), isFalse);
      expect(File('lib/l10n/app_localizations_de.dart').existsSync(), isFalse);
    });
  });
}
