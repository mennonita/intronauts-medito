import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/services/subscription/purchase_client.dart';
import 'package:medito/utils/logger.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

const String _revenueCatIosKeyDefine = String.fromEnvironment(
  'REVENUECAT_IOS_KEY',
);
const String _revenueCatAndroidKeyDefine = String.fromEnvironment(
  'REVENUECAT_ANDROID_KEY',
);

/// Resuelve la llave pública de RevenueCat para la plataforma activa.
///
/// Devuelve cadena vacía siempre para Casa Tíbet o plataformas no móviles.
String resolveRevenueCatApiKey({
  AppBrand? brand,
  String? iosApiKey,
  String? androidApiKey,
  TargetPlatform? platform,
  bool? isWeb,
}) {
  final effectiveBrand = brand ?? currentBrand;
  if (effectiveBrand == AppBrand.casaTibet) {
    return '';
  }
  if (isWeb ?? kIsWeb) {
    return '';
  }
  final target = platform ?? defaultTargetPlatform;
  return switch (target) {
    TargetPlatform.iOS => (iosApiKey ?? _revenueCatIosKeyDefine).trim(),
    TargetPlatform.android =>
      (androidApiKey ?? _revenueCatAndroidKeyDefine).trim(),
    _ => '',
  };
}

/// Indica si el SDK real de RevenueCat tiene credenciales configuradas para
/// esta compilación y plataforma (nunca true en Casa Tíbet).
bool hasRevenueCatCredentials({
  AppBrand? brand,
  String? iosApiKey,
  String? androidApiKey,
  TargetPlatform? platform,
  bool? isWeb,
}) {
  return resolveRevenueCatApiKey(
    brand: brand,
    iosApiKey: iosApiKey,
    androidApiKey: androidApiKey,
    platform: platform,
    isWeb: isWeb,
  ).isNotEmpty;
}

/// Mapea códigos de error de RevenueCat a [PurchaseOutcome] seguros para UI,
/// sin filtrar trazas ni detalles internos del SDK.
PurchaseOutcome mapPurchasesErrorCodeToOutcome(PurchasesErrorCode code) {
  return switch (code) {
    PurchasesErrorCode.purchaseCancelledError => PurchaseOutcome.cancelled,
    PurchasesErrorCode.paymentPendingError => PurchaseOutcome.pending,
    PurchasesErrorCode.networkError ||
    PurchasesErrorCode.offlineConnectionError =>
      const PurchaseOutcome.failed('network_error'),
    PurchasesErrorCode.purchaseNotAllowedError ||
    PurchasesErrorCode.ineligibleError =>
      const PurchaseOutcome.failed('purchase_not_allowed'),
    PurchasesErrorCode.productNotAvailableForPurchaseError =>
      const PurchaseOutcome.failed('product_unavailable'),
    PurchasesErrorCode.storeProblemError =>
      const PurchaseOutcome.failed('store_problem'),
    _ => const PurchaseOutcome.failed('purchase_failed'),
  };
}

/// Implementación real de compras in-app sobre `purchases_flutter` (RevenueCat).
///
/// Solo se inicializa cuando `!isCasaTibet`, la plataforma es iOS o Android y
/// la llave `REVENUECAT_IOS_KEY` / `REVENUECAT_ANDROID_KEY` no está vacía.
class RevenueCatPurchaseClient implements SubscriptionPurchaseClient {
  RevenueCatPurchaseClient({
    AppBrand? brand,
    String? iosApiKey,
    String? androidApiKey,
    TargetPlatform? platform,
    bool? isWeb,
  }) : _brand = brand,
       _iosApiKey = iosApiKey,
       _androidApiKey = androidApiKey,
       _platform = platform,
       _isWeb = isWeb;

  final AppBrand? _brand;
  final String? _iosApiKey;
  final String? _androidApiKey;
  final TargetPlatform? _platform;
  final bool? _isWeb;

  bool _configured = false;
  bool _identityVerified = false;
  String? _configuredUserId;
  final Map<String, Package> _packagesByStoreId = <String, Package>{};
  final Map<String, Package> _packagesByIdentifier = <String, Package>{};

  bool get _isBlockedByBrand => (_brand ?? currentBrand) == AppBrand.casaTibet;

  String get _apiKey => resolveRevenueCatApiKey(
    brand: _brand,
    iosApiKey: _iosApiKey,
    androidApiKey: _androidApiKey,
    platform: _platform,
    isWeb: _isWeb,
  );

  @override
  bool get isSandbox => false;

  bool get isConfigured => _configured;

  @override
  Future<void> configure({required String appUserId}) async {
    if (_isBlockedByBrand) return;

    final apiKey = _apiKey;
    if (apiKey.isEmpty) {
      AppLogger.d(
        'SUBSCRIPTION',
        'RevenueCat API key not configured for current platform; skipping SDK setup.',
      );
      return;
    }

    final normalizedUserId = appUserId.trim();

    try {
      if (!_configured) {
        final alreadyConfigured = await Purchases.isConfigured;
        if (!alreadyConfigured) {
          final config = PurchasesConfiguration(apiKey)
            ..appUserID = normalizedUserId.isEmpty ? null : normalizedUserId;
          await Purchases.configure(config);
        }
        _configured = true;
      }

      if (normalizedUserId.isNotEmpty &&
          _configuredUserId != normalizedUserId) {
        _identityVerified = false;
        await Purchases.logIn(normalizedUserId);
        _configuredUserId = normalizedUserId;
        _identityVerified = true;
      } else if (normalizedUserId.isNotEmpty &&
          _configuredUserId == normalizedUserId) {
        _identityVerified = true;
      }
    } on PlatformException catch (e) {
      _identityVerified = false;
      final code = PurchasesErrorHelper.getErrorCode(e);
      AppLogger.w(
        'SUBSCRIPTION',
        'RevenueCat configure/logIn failed with code: ${code.name}',
      );
    } catch (e) {
      _identityVerified = false;
      AppLogger.w('SUBSCRIPTION', 'RevenueCat configure/logIn error: $e');
    }
  }

  @override
  Future<List<SubscriptionProduct>> fetchOfferings() async {
    if (_isBlockedByBrand || !_configured) {
      return const [];
    }

    try {
      final offerings = await Purchases.getOfferings();
      final packages = offerings.current?.availablePackages ?? const <Package>[];

      _packagesByStoreId.clear();
      _packagesByIdentifier.clear();

      final products = <SubscriptionProduct>[];
      for (final pkg in packages) {
        final storeProduct = pkg.storeProduct;
        _packagesByStoreId[storeProduct.identifier] = pkg;
        _packagesByIdentifier[pkg.identifier] = pkg;

        products.add(
          SubscriptionProduct(
            id: pkg.identifier,
            code: pkg.identifier,
            title: storeProduct.title,
            description: storeProduct.description,
            billingPeriod: _billingPeriodForPackage(pkg.packageType),
            storeProductId: storeProduct.identifier,
            displayPrice: storeProduct.priceString,
            currency: storeProduct.currencyCode,
            isSandbox: false,
          ),
        );
      }
      return products;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      AppLogger.w(
        'SUBSCRIPTION',
        'RevenueCat getOfferings failed with code: ${code.name}',
      );
      return const [];
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'RevenueCat getOfferings error: $e');
      return const [];
    }
  }

  @override
  Future<PurchaseOutcome> purchaseProduct(SubscriptionProduct product) async {
    if (_isBlockedByBrand) {
      return PurchaseOutcome.cancelled;
    }
    if (!_configured || !_identityVerified) {
      return const PurchaseOutcome.failed('store_identity_unverified');
    }

    try {
      var packageToBuy =
          _packagesByStoreId[product.storeProductId] ??
          _packagesByIdentifier[product.id] ??
          _packagesByIdentifier[product.code];

      if (packageToBuy == null) {
        await fetchOfferings();
        packageToBuy =
            _packagesByStoreId[product.storeProductId] ??
            _packagesByIdentifier[product.id] ??
            _packagesByIdentifier[product.code];
      }

      if (packageToBuy != null) {
        await Purchases.purchase(PurchaseParams.package(packageToBuy));
        return PurchaseOutcome.purchased;
      }

      if (product.storeProductId.trim().isEmpty) {
        return const PurchaseOutcome.failed('product_unavailable');
      }

      final storeProducts = await Purchases.getProducts(
        <String>[product.storeProductId],
      );
      if (storeProducts.isEmpty) {
        return const PurchaseOutcome.failed('product_unavailable');
      }

      await Purchases.purchase(
        PurchaseParams.storeProduct(storeProducts.first),
      );
      return PurchaseOutcome.purchased;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      AppLogger.w(
        'SUBSCRIPTION',
        'RevenueCat purchase failed with code: ${code.name}',
      );
      return mapPurchasesErrorCodeToOutcome(code);
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'RevenueCat purchase unexpected error: $e');
      return const PurchaseOutcome.failed('purchase_failed');
    }
  }

  @override
  Future<bool> restorePurchases() async {
    if (_isBlockedByBrand || !_configured || !_identityVerified) {
      return false;
    }

    try {
      final customerInfo = await Purchases.restorePurchases();
      return customerInfo.entitlements.active.isNotEmpty;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      AppLogger.w(
        'SUBSCRIPTION',
        'RevenueCat restorePurchases failed with code: ${code.name}',
      );
      throw SubscriptionStoreException(code.name);
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'RevenueCat restorePurchases error: $e');
      throw const SubscriptionStoreException('restore_failed');
    }
  }

  @override
  Future<void> logOut() async {
    if (_isBlockedByBrand || !_configured) return;
    try {
      await Purchases.logOut();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code != PurchasesErrorCode.logOutWithAnonymousUserError) {
        AppLogger.w(
          'SUBSCRIPTION',
          'RevenueCat logOut failed with code: ${code.name}',
        );
      }
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'RevenueCat logOut error: $e');
    } finally {
      _configuredUserId = null;
      _packagesByStoreId.clear();
      _packagesByIdentifier.clear();
    }
  }
}

String _billingPeriodForPackage(PackageType type) {
  return switch (type) {
    PackageType.annual => 'annual',
    PackageType.sixMonth => 'six_month',
    PackageType.threeMonth => 'three_month',
    PackageType.twoMonth => 'two_month',
    PackageType.monthly => 'monthly',
    PackageType.weekly => 'weekly',
    PackageType.lifetime => 'lifetime',
    PackageType.custom || PackageType.unknown => 'custom',
  };
}
