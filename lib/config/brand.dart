import 'package:flutter/services.dart';

/// Marca de la app. El mismo código compila Intronauts y Casa Tíbet; la marca
/// se elige al compilar con `--dart-define=BRAND=casa_tibet` (o la clave
/// `"BRAND"` en el archivo de `--dart-define-from-file`) o se deduce del
/// flavor nativo (`casaTibetDev` / `casaTibetProd`). Sin valor = Intronauts.
///
/// `APP_NAME` (opcional) reemplaza el nombre visible de la marca.
enum AppBrand { intronauts, casaTibet }

/// Traduce el valor de `BRAND` a una marca. Acepta `casa_tibet`, `casa-tibet`,
/// `casatibet`, `Casa Tíbet` o `ct`; cualquier otro valor es Intronauts.
AppBrand appBrandFromDefine(String raw) {
  final normalized = raw
      .trim()
      .toLowerCase()
      .replaceAll('í', 'i')
      .replaceAll(RegExp(r'[\s_\-]'), '');
  if (normalized == 'casatibet' || normalized == 'ct') {
    return AppBrand.casaTibet;
  }
  return AppBrand.intronauts;
}

/// Resuelve la marca activa a partir del flavor nativo (`appFlavor`) y
/// `--dart-define=BRAND=...`. Rechaza contradicciones cuando el flavor nativo
/// identifica explícitamente una marca distinta a `BRAND`.
AppBrand resolveAppBrand({String? brandDefine, String? flavor}) {
  final normalizedFlavor = (flavor ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_\-]'), '');
  final AppBrand? nativeBrand = normalizedFlavor.startsWith('casatibet')
      ? AppBrand.casaTibet
      : normalizedFlavor.startsWith('intronauts')
      ? AppBrand.intronauts
      : null;

  final trimmedDefine = (brandDefine ?? '').trim();
  if (trimmedDefine.isNotEmpty) {
    final definedBrand = appBrandFromDefine(trimmedDefine);
    if (nativeBrand != null && definedBrand != nativeBrand) {
      throw StateError(
        'Conflicto de marca: BRAND="$trimmedDefine" contradice el flavor nativo "$flavor".',
      );
    }
    return definedBrand;
  }
  return nativeBrand ?? AppBrand.intronauts;
}

const _brandDefine = String.fromEnvironment('BRAND');
const _appNameDefine = String.fromEnvironment('APP_NAME');

/// Marca de esta compilación.
final AppBrand currentBrand = resolveAppBrand(
  brandDefine: _brandDefine,
  flavor: appFlavor,
);

bool get isCasaTibet => currentBrand == AppBrand.casaTibet;

/// Nombre visible de la marca.
String brandAppName({
  AppBrand? brand,
  String appNameOverride = _appNameDefine,
}) {
  if (appNameOverride.trim().isNotEmpty) return appNameOverride.trim();
  return switch (brand ?? currentBrand) {
    AppBrand.intronauts => 'Intronauts',
    AppBrand.casaTibet => 'Casa Tíbet',
  };
}

/// Identificador de tienda (applicationId en Android / bundle ID en iOS).
String brandBundleId({AppBrand? brand}) {
  return switch (brand ?? currentBrand) {
    AppBrand.intronauts => 'app.intronauts.mobile',
    AppBrand.casaTibet => 'mx.casatibet.app',
  };
}

/// App Group compartido entre la app principal y los widgets de iOS.
String brandWidgetGroupId({AppBrand? brand}) {
  return 'group.${brandBundleId(brand: brand)}.widget';
}

/// Esquema de URL propio de la marca para enlaces profundos y atajos.
String brandUrlScheme({AppBrand? brand}) {
  return brandBundleId(brand: brand);
}

/// Dominio principal de enlaces web de la marca.
String brandHostName({AppBrand? brand}) {
  return switch (brand ?? currentBrand) {
    AppBrand.intronauts => 'intronauts.app',
    AppBrand.casaTibet => 'casatibet.org.mx',
  };
}

/// Prefijo corto en minúsculas para nombres de archivo exportados o compartidos.
String brandFileSlug({AppBrand? brand}) {
  return switch (brand ?? currentBrand) {
    AppBrand.intronauts => 'intronauts',
    AppBrand.casaTibet => 'casa-tibet',
  };
}

final _upperIntronautsPattern = RegExp(
  r'(?<![A-Za-z0-9_@/-])(?<![A-Za-z0-9]\.)INTRONAUTS(?![A-Za-z0-9_@/-])(?!\.[A-Za-z0-9])',
);
final _titleIntronautsPattern = RegExp(
  r'(?<![A-Za-z0-9_@/-])(?<![A-Za-z0-9]\.)Intronauts(?![A-Za-z0-9_@/-])(?!\.[A-Za-z0-9])',
);
final _upperMeditoPattern = RegExp(
  r'(?<![A-Za-z0-9_@/-])(?<![A-Za-z0-9]\.)MEDITO(?![A-Za-z0-9_@/-])(?!\.[A-Za-z0-9])',
);
final _titleMeditoPattern = RegExp(
  r'(?<![A-Za-z0-9_@/-])(?<![A-Za-z0-9]\.)Medito(?![A-Za-z0-9_@/-])(?!\.[A-Za-z0-9])',
);

/// Cambia «Intronauts» y «Medito» por el nombre de la marca en un texto
/// visible, conservando mayúsculas/minúsculas y sin alterar URLs ni
/// identificadores técnicos.
String brandCopy(String text, {String? appName, AppBrand? brand}) {
  final name = appName ?? brandAppName(brand: brand);
  final upper = name.toUpperCase();
  var result = text
      .replaceAll(_upperMeditoPattern, upper)
      .replaceAll(_titleMeditoPattern, name);
  if (name != 'Intronauts') {
    result = result
        .replaceAll(_upperIntronautsPattern, upper)
        .replaceAll(_titleIntronautsPattern, name);
  }
  return result;
}
