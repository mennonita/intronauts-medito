import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/services/deep_link_service.dart';

void main() {
  group('classifyBrandDeepLink - aislamiento y reconocimiento por marca', () {
    test('reconoce el dominio de Casa Tíbet y rechaza el de Intronauts', () {
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://casatibet.org.mx/tracks/shamatha-1'),
          brand: AppBrand.casaTibet,
        ),
        const BrandDeepLinkMatch(
          kind: BrandDeepLinkKind.track,
          id: 'shamatha-1',
        ),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://www.casatibet.org.mx/packs/curso-intro'),
          brand: AppBrand.casaTibet,
        ),
        const BrandDeepLinkMatch(
          kind: BrandDeepLinkKind.pack,
          id: 'curso-intro',
        ),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://intronauts.app/tracks/shamatha-1'),
          brand: AppBrand.casaTibet,
        ),
        isNull,
      );
    });

    test('reconoce el dominio de Intronauts y rechaza el de Casa Tíbet', () {
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://intronauts.app/tracks/breath-101'),
          brand: AppBrand.intronauts,
        ),
        const BrandDeepLinkMatch(
          kind: BrandDeepLinkKind.track,
          id: 'breath-101',
        ),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://www.intronauts.app/packs/foundations'),
          brand: AppBrand.intronauts,
        ),
        const BrandDeepLinkMatch(
          kind: BrandDeepLinkKind.pack,
          id: 'foundations',
        ),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://casatibet.org.mx/tracks/breath-101'),
          brand: AppBrand.intronauts,
        ),
        isNull,
      );
    });

    test('soporta esquemas de URL propios de cada marca', () {
      expect(
        classifyBrandDeepLink(
          Uri.parse('mx.casatibet.app://bardo'),
          brand: AppBrand.casaTibet,
        ),
        const BrandDeepLinkMatch(kind: BrandDeepLinkKind.bardo),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('mx.casatibet.app://medito/journeys/camino-calma'),
          brand: AppBrand.casaTibet,
        ),
        const BrandDeepLinkMatch(
          kind: BrandDeepLinkKind.journey,
          id: 'camino-calma',
        ),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('app.intronauts.mobile://journal'),
          brand: AppBrand.intronauts,
        ),
        const BrandDeepLinkMatch(kind: BrandDeepLinkKind.journal),
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('mx.casatibet.app://bardo'),
          brand: AppBrand.intronauts,
        ),
        isNull,
      );
    });

    test('rechaza hosts externos, esquemas no soportados y enlaces solo UTM', () {
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://evil.example/tracks/123'),
          brand: AppBrand.casaTibet,
        ),
        isNull,
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('http://casatibet.org.mx/bardo'),
          brand: AppBrand.casaTibet,
        ),
        isNull,
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://casatibet.org.mx/?utm_source=newsletter'),
          brand: AppBrand.casaTibet,
        ),
        isNull,
      );
      expect(
        classifyBrandDeepLink(
          Uri.parse('https://intronauts.app/otp/123456'),
          brand: AppBrand.intronauts,
        ),
        isNull,
      );
    });
  });

  group('classifyBrandDeepLink - nuevas rutas de lanzamiento v1', () {
    for (final entry in <(AppBrand, String)>[
      (AppBrand.casaTibet, 'casatibet.org.mx'),
      (AppBrand.intronauts, 'intronauts.app'),
    ]) {
      final brand = entry.$1;
      final host = entry.$2;

      test('clasifica rutas nuevas en $host', () {
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/bardo'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(kind: BrandDeepLinkKind.bardo),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/bardo/entry-42'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(
            kind: BrandDeepLinkKind.bardo,
            id: 'entry-42',
          ),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/journeys/sendero-compasion'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(
            kind: BrandDeepLinkKind.journey,
            id: 'sendero-compasion',
          ),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/journeys'),
            brand: brand,
          ),
          isNull,
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/journal'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(kind: BrandDeepLinkKind.journal),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/policies'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(kind: BrandDeepLinkKind.policies),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/policies/terms'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(
            kind: BrandDeepLinkKind.policies,
            id: 'terms',
          ),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/public/policies'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(kind: BrandDeepLinkKind.policies),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/public/policies/terms'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(
            kind: BrandDeepLinkKind.policies,
            id: 'terms',
          ),
        );
        expect(
          classifyBrandDeepLink(
            Uri.parse('https://$host/subscription'),
            brand: brand,
          ),
          const BrandDeepLinkMatch(kind: BrandDeepLinkKind.subscription),
        );
      });
    }
  });

  group('AndroidManifest App Links - nunca intercepta /public/account-deletion', () {
    test('todo intent-filter HTTPS restringe rutas y excluye /public/account-deletion', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final filters = RegExp(
        r'<intent-filter[^>]*>([\s\S]*?)</intent-filter>',
      ).allMatches(manifest);

      var httpsFilterCount = 0;
      for (final match in filters) {
        final body = match.group(1) ?? '';
        if (!body.contains('android:scheme="https"')) continue;
        httpsFilterCount++;

        final paths = RegExp(r'android:path="([^"]+)"')
            .allMatches(body)
            .map((m) => m.group(1)!)
            .toList();
        final prefixes = RegExp(r'android:pathPrefix="([^"]+)"')
            .allMatches(body)
            .map((m) => m.group(1)!)
            .toList();

        // Ningún filtro HTTPS puede carecer de ruta explícita (atraparía todo el host).
        expect(
          paths.isNotEmpty || prefixes.isNotEmpty,
          isTrue,
          reason: 'Un intent-filter HTTPS sin path/pathPrefix interceptaría /public/account-deletion',
        );

        const deletionPath = '/public/account-deletion';
        final matchesDeletion = paths.contains(deletionPath) ||
            prefixes.any((prefix) => deletionPath.startsWith(prefix));
        expect(
          matchesDeletion,
          isFalse,
          reason: 'El filtro HTTPS no debe coincidir con $deletionPath',
        );
      }

      expect(httpsFilterCount, greaterThanOrEqualTo(2));
    });
  });
}
