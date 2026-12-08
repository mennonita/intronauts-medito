import 'package:firebase_core/firebase_core.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/utils/logger.dart';

/// Configuración de Firebase estrictamente aislada por marca.
///
/// Solo inicializa Firebase cuando `FIREBASE_ENABLED=true` y existen
/// credenciales completas para la marca activa (o configuración nativa
/// válida de esa marca). Nunca mezcla credenciales genéricas ni de otra
/// marca, y si no hay credenciales la app arranca limpia sin fallar.
class BrandFirebaseOptions {
  static const _casaTibetApiKey = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_API_KEY',
  );
  static const _casaTibetAppId = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_APP_ID',
  );
  static const _casaTibetSenderId = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _casaTibetProjectId = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_PROJECT_ID',
  );
  static const _casaTibetStorageBucket = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_STORAGE_BUCKET',
  );
  static const _casaTibetIosBundleId = String.fromEnvironment(
    'CASA_TIBET_FIREBASE_IOS_BUNDLE_ID',
  );

  static const _intronautsApiKey = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_API_KEY',
  );
  static const _intronautsAppId = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_APP_ID',
  );
  static const _intronautsSenderId = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _intronautsProjectId = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_PROJECT_ID',
  );
  static const _intronautsStorageBucket = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_STORAGE_BUCKET',
  );
  static const _intronautsIosBundleId = String.fromEnvironment(
    'INTRONAUTS_FIREBASE_IOS_BUNDLE_ID',
  );

  /// Indica si Firebase quedó realmente inicializado en este proceso.
  static bool get isInitialized {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static bool _isPlaceholderValue(String value) {
    final lower = value.trim().toLowerCase();
    return lower.isEmpty ||
        lower.startsWith('mock-') ||
        lower.contains('placeholder');
  }

  /// Devuelve las opciones de Firebase exclusivamente para la marca indicada,
  /// o `null` si faltan credenciales reales para esa marca.
  static FirebaseOptions? currentPlatformFor({
    AppBrand? brand,
    String? apiKeyOverride,
    String? appIdOverride,
    String? messagingSenderIdOverride,
    String? projectIdOverride,
    String? storageBucketOverride,
    String? iosBundleIdOverride,
  }) {
    final targetBrand = brand ?? currentBrand;
    final apiKey =
        (apiKeyOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetApiKey
                    : _intronautsApiKey))
            .trim();
    final appId =
        (appIdOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetAppId
                    : _intronautsAppId))
            .trim();
    final senderId =
        (messagingSenderIdOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetSenderId
                    : _intronautsSenderId))
            .trim();
    final projectId =
        (projectIdOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetProjectId
                    : _intronautsProjectId))
            .trim();
    final storageBucket =
        (storageBucketOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetStorageBucket
                    : _intronautsStorageBucket))
            .trim();
    final iosBundleId =
        (iosBundleIdOverride ??
                (targetBrand == AppBrand.casaTibet
                    ? _casaTibetIosBundleId
                    : _intronautsIosBundleId))
            .trim();

    if (_isPlaceholderValue(apiKey) ||
        _isPlaceholderValue(appId) ||
        _isPlaceholderValue(senderId) ||
        _isPlaceholderValue(projectId)) {
      return null;
    }

    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
      storageBucket: storageBucket.isNotEmpty ? storageBucket : null,
      iosBundleId: iosBundleId.isNotEmpty
          ? iosBundleId
          : brandBundleId(brand: targetBrand),
    );
  }

  /// Inicializa Firebase solo si está habilitado y existen opciones válidas
  /// para la marca (o configuración nativa válida). Regresa `true` solo si
  /// Firebase quedó activo.
  static Future<bool> initializeIfConfigured({
    AppBrand? brand,
    bool? enabled,
    bool? mockMode,
  }) async {
    final isEnabled = enabled ?? firebaseEnabled;
    final isMock = mockMode ?? isMockMode;
    if (isMock || !isEnabled) {
      return false;
    }
    if (isInitialized) {
      return true;
    }
    final options = currentPlatformFor(brand: brand);
    try {
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        // Intenta configuración nativa empaquetada para esta marca; si no hay
        // credenciales nativas, captura el error y arranca sin Firebase.
        await Firebase.initializeApp();
      }
      return isInitialized;
    } catch (e) {
      AppLogger.w(
        'FIREBASE',
        'Firebase habilitado sin credenciales válidas para ${brandAppName(brand: brand)}; se omite la inicialización: $e',
      );
      return false;
    }
  }
}
