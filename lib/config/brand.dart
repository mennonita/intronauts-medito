/// Marca de la app. El mismo código compila Intronauts y Casa Tíbet; la marca
/// se elige al compilar con `--dart-define=BRAND=casa_tibet` (o la clave
/// `"BRAND"` en el archivo de `--dart-define-from-file`). Sin valor = Intronauts.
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

const _brandDefine = String.fromEnvironment('BRAND');
const _appNameDefine = String.fromEnvironment('APP_NAME');

/// Marca de esta compilación.
final AppBrand currentBrand = appBrandFromDefine(_brandDefine);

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

/// Cambia «Intronauts» por el nombre de la marca en un texto traducido.
/// Los textos de l10n nombran a Intronauts; así sirven a otras marcas sin
/// duplicar cada clave.
String brandCopy(String text, {String? appName}) {
  final name = appName ?? brandAppName();
  if (name == 'Intronauts') return text;
  return text
      .replaceAll('INTRONAUTS', name.toUpperCase())
      .replaceAll('Intronauts', name);
}
