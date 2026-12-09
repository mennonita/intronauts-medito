import 'dart:async';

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
    int Function()? httpSessionEpochProvider,
    @visibleForTesting Future<bool> Function()? isConfiguredCheck,
    @visibleForTesting
    Future<void> Function(PurchasesConfiguration config)? configureSdk,
    @visibleForTesting Future<void> Function(String appUserId)? logInSdk,
    @visibleForTesting Future<void> Function()? logOutSdk,
    @visibleForTesting Future<Offerings> Function()? getOfferingsSdk,
    @visibleForTesting Future<void> Function(PurchaseParams params)? purchaseSdk,
    @visibleForTesting
    Future<List<StoreProduct>> Function(List<String> productIds)?
    getProductsSdk,
    @visibleForTesting
    Future<bool> Function()? restoreHasActiveEntitlementsSdk,
  }) : _brand = brand,
       _iosApiKey = iosApiKey,
       _androidApiKey = androidApiKey,
       _platform = platform,
       _isWeb = isWeb,
       _httpSessionEpochProvider = httpSessionEpochProvider,
       _isConfiguredCheck = isConfiguredCheck ?? _defaultIsConfiguredCheck,
       _configureSdk = configureSdk ?? _defaultConfigureSdk,
       _logInSdk = logInSdk ?? _defaultLogInSdk,
       _logOutSdk = logOutSdk ?? _defaultLogOutSdk,
       _getOfferingsSdk = getOfferingsSdk ?? _defaultGetOfferingsSdk,
       _purchaseSdk = purchaseSdk ?? _defaultPurchaseSdk,
       _getProductsSdk = getProductsSdk ?? _defaultGetProductsSdk,
       _restoreHasActiveEntitlementsSdk =
           restoreHasActiveEntitlementsSdk ??
           _defaultRestoreHasActiveEntitlementsSdk;

  static Future<bool> _defaultIsConfiguredCheck() => Purchases.isConfigured;
  static Future<void> _defaultConfigureSdk(PurchasesConfiguration config) =>
      Purchases.configure(config);
  static Future<void> _defaultLogInSdk(String appUserId) async {
    await Purchases.logIn(appUserId);
  }

  static Future<void> _defaultLogOutSdk() async {
    await Purchases.logOut();
  }

  static Future<Offerings> _defaultGetOfferingsSdk() =>
      Purchases.getOfferings();
  static Future<void> _defaultPurchaseSdk(PurchaseParams params) async {
    await Purchases.purchase(params);
  }

  static Future<List<StoreProduct>> _defaultGetProductsSdk(
    List<String> productIds,
  ) => Purchases.getProducts(productIds);
  static Future<bool> _defaultRestoreHasActiveEntitlementsSdk() async {
    final customerInfo = await Purchases.restorePurchases();
    return customerInfo.entitlements.active.isNotEmpty;
  }

  final AppBrand? _brand;
  final String? _iosApiKey;
  final String? _androidApiKey;
  final TargetPlatform? _platform;
  final bool? _isWeb;
  final int Function()? _httpSessionEpochProvider;
  final Future<bool> Function() _isConfiguredCheck;
  final Future<void> Function(PurchasesConfiguration config) _configureSdk;
  final Future<void> Function(String appUserId) _logInSdk;
  final Future<void> Function() _logOutSdk;
  final Future<Offerings> Function() _getOfferingsSdk;
  final Future<void> Function(PurchaseParams params) _purchaseSdk;
  final Future<List<StoreProduct>> Function(List<String> productIds)
  _getProductsSdk;
  final Future<bool> Function() _restoreHasActiveEntitlementsSdk;

  bool _configured = false;
  bool _identityVerified = false;
  String? _configuredUserId;
  String? _pendingUserId;
  int? _verifiedHttpSessionEpoch;
  bool _lastRestoreFoundActiveEntitlement = false;
  int _identityGeneration = 0;
  Future<void> _operationQueue = Future<void>.value();
  final Map<String, Package> _packagesByStoreId = <String, Package>{};
  final Map<String, Package> _packagesByIdentifier = <String, Package>{};

  Future<T> _enqueueOperation<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _operationQueue = _operationQueue.then((_) async {
      try {
        final result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  bool _isHttpSessionEpochCurrent([int? expectedHttpEpoch]) {
    final provider = _httpSessionEpochProvider;
    if (provider == null) return true;
    final current = provider();
    if (expectedHttpEpoch != null && current != expectedHttpEpoch) {
      return false;
    }
    if (_verifiedHttpSessionEpoch != null &&
        current != _verifiedHttpSessionEpoch) {
      return false;
    }
    return true;
  }

  bool _isIdentityStillValid({
    required int expectedGeneration,
    required String expectedUserId,
    int? expectedHttpEpoch,
  }) =>
      _identityGeneration == expectedGeneration &&
      isIdentityVerified &&
      _configuredUserId == expectedUserId &&
      _isHttpSessionEpochCurrent(expectedHttpEpoch);

  /// Invalida síncronamente la identidad verificada en tienda y descarta
  /// cualquier `getOfferings`, compra o restauración en vuelo. Se invoca en el
  /// mismo instante en que rotan las credenciales HTTP (p.ej. recuperación por
  /// correo) antes de esperar `/me`.
  void invalidateSessionIdentity() {
    _identityGeneration++;
    _pendingUserId = null;
    _clearVerifiedIdentity();
    _packagesByStoreId.clear();
    _packagesByIdentifier.clear();
  }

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

  bool get isIdentityVerified =>
      _configured &&
      _identityVerified &&
      (_configuredUserId?.isNotEmpty ?? false) &&
      _isHttpSessionEpochCurrent();

  String? get verifiedUserId => isIdentityVerified ? _configuredUserId : null;

  bool get lastRestoreFoundActiveEntitlement =>
      _lastRestoreFoundActiveEntitlement;

  bool isIdentityVerifiedFor(String appUserId) {
    final normalized = appUserId.trim();
    return normalized.isNotEmpty &&
        isIdentityVerified &&
        _configuredUserId == normalized;
  }

  void _clearVerifiedIdentity() {
    _identityVerified = false;
    _configuredUserId = null;
    _verifiedHttpSessionEpoch = null;
    _lastRestoreFoundActiveEntitlement = false;
  }

  @override
  Future<void> configure({required String appUserId}) async {
    if (_isBlockedByBrand) {
      _identityGeneration++;
      _pendingUserId = null;
      _clearVerifiedIdentity();
      return;
    }

    final normalizedUserId = appUserId.trim();
    if (normalizedUserId.isEmpty) {
      // Usuario vacío o sin autenticar: invalida identidad previa y cierra sesión en RevenueCat.
      await logOut();
      return;
    }

    final apiKey = _apiKey;
    if (apiKey.isEmpty) {
      _identityGeneration++;
      _pendingUserId = null;
      _clearVerifiedIdentity();
      AppLogger.d(
        'SUBSCRIPTION',
        'RevenueCat API key not configured for current platform; skipping SDK setup.',
      );
      return;
    }

    final isDifferentUser =
        (_configuredUserId != null && _configuredUserId != normalizedUserId) ||
        (_pendingUserId != null && _pendingUserId != normalizedUserId);
    if (isDifferentUser) {
      // Cambio de cuenta: limpia verificación anterior y avanza generación antes de autenticar.
      _identityGeneration++;
      _clearVerifiedIdentity();
      _packagesByStoreId.clear();
      _packagesByIdentifier.clear();
    }
    _pendingUserId = normalizedUserId;
    final capturedGeneration = _identityGeneration;
    final capturedHttpEpoch = _httpSessionEpochProvider?.call();

    bool isConfigureStillCurrent() =>
        capturedGeneration == _identityGeneration &&
        _pendingUserId == normalizedUserId &&
        (_httpSessionEpochProvider == null ||
            _httpSessionEpochProvider() == capturedHttpEpoch);

    await _enqueueOperation<void>(() async {
      if (!isConfigureStillCurrent()) {
        return;
      }

      try {
        if (!_configured) {
          final alreadyConfigured = await _isConfiguredCheck();
          if (!isConfigureStillCurrent()) {
            return;
          }
          if (!alreadyConfigured) {
            final config = PurchasesConfiguration(apiKey)
              ..appUserID = normalizedUserId;
            await _configureSdk(config);
          }
          _configured = true;
        }

        if (!isConfigureStillCurrent()) {
          return;
        }

        if (_configuredUserId != normalizedUserId || !isIdentityVerified) {
          _clearVerifiedIdentity();
          await _logInSdk(normalizedUserId);
          if (!isConfigureStillCurrent()) {
            return;
          }
          _configuredUserId = normalizedUserId;
          _verifiedHttpSessionEpoch = capturedHttpEpoch;
          _identityVerified = true;
        }
      } on PlatformException catch (e) {
        if (capturedGeneration == _identityGeneration) {
          _identityGeneration++;
          _clearVerifiedIdentity();
        }
        final code = PurchasesErrorHelper.getErrorCode(e);
        AppLogger.w(
          'SUBSCRIPTION',
          'RevenueCat configure/logIn failed with code: ${code.name}',
        );
      } catch (e) {
        if (capturedGeneration == _identityGeneration) {
          _identityGeneration++;
          _clearVerifiedIdentity();
        }
        AppLogger.w('SUBSCRIPTION', 'RevenueCat configure/logIn error: $e');
      }
    });
  }

  @override
  Future<List<SubscriptionProduct>> fetchOfferings() async {
    if (_isBlockedByBrand || !_configured) {
      return const [];
    }

    final startGeneration = _identityGeneration;
    final startHttpEpoch = _httpSessionEpochProvider?.call();
    try {
      final offerings = await _getOfferingsSdk();
      if (startGeneration != _identityGeneration ||
          (_httpSessionEpochProvider != null &&
              _httpSessionEpochProvider() != startHttpEpoch)) {
        return const [];
      }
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
    final expectedUserId = verifiedUserId;
    final startGeneration = _identityGeneration;
    final startHttpEpoch = _httpSessionEpochProvider?.call();
    if (expectedUserId == null || !isIdentityVerified) {
      return const PurchaseOutcome.failed('store_identity_unverified');
    }

    try {
      var packageToBuy =
          _packagesByStoreId[product.storeProductId] ??
          _packagesByIdentifier[product.id] ??
          _packagesByIdentifier[product.code];

      if (packageToBuy == null) {
        await fetchOfferings();
        if (!_isIdentityStillValid(
          expectedGeneration: startGeneration,
          expectedUserId: expectedUserId,
          expectedHttpEpoch: startHttpEpoch,
        )) {
          return const PurchaseOutcome.failed('store_identity_unverified');
        }
        packageToBuy =
            _packagesByStoreId[product.storeProductId] ??
            _packagesByIdentifier[product.id] ??
            _packagesByIdentifier[product.code];
      }

      if (packageToBuy != null) {
        final selectedPackage = packageToBuy;
        return await _enqueueOperation<PurchaseOutcome>(() async {
          if (!_isIdentityStillValid(
            expectedGeneration: startGeneration,
            expectedUserId: expectedUserId,
            expectedHttpEpoch: startHttpEpoch,
          )) {
            return const PurchaseOutcome.failed('store_identity_unverified');
          }
          await _purchaseSdk(PurchaseParams.package(selectedPackage));
          return PurchaseOutcome.purchased;
        });
      }

      if (product.storeProductId.trim().isEmpty) {
        return const PurchaseOutcome.failed('product_unavailable');
      }

      final storeProducts = await _getProductsSdk(
        <String>[product.storeProductId],
      );
      if (!_isIdentityStillValid(
        expectedGeneration: startGeneration,
        expectedUserId: expectedUserId,
        expectedHttpEpoch: startHttpEpoch,
      )) {
        return const PurchaseOutcome.failed('store_identity_unverified');
      }
      if (storeProducts.isEmpty) {
        return const PurchaseOutcome.failed('product_unavailable');
      }

      final selectedStoreProduct = storeProducts.first;
      return await _enqueueOperation<PurchaseOutcome>(() async {
        if (!_isIdentityStillValid(
          expectedGeneration: startGeneration,
          expectedUserId: expectedUserId,
          expectedHttpEpoch: startHttpEpoch,
        )) {
          return const PurchaseOutcome.failed('store_identity_unverified');
        }
        await _purchaseSdk(
          PurchaseParams.storeProduct(selectedStoreProduct),
        );
        return PurchaseOutcome.purchased;
      });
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
    _lastRestoreFoundActiveEntitlement = false;
    if (_isBlockedByBrand) {
      return false;
    }
    final expectedUserId = verifiedUserId;
    final startGeneration = _identityGeneration;
    final startHttpEpoch = _httpSessionEpochProvider?.call();
    if (expectedUserId == null || !isIdentityVerified) {
      throw const SubscriptionStoreException('store_identity_unverified');
    }

    try {
      return await _enqueueOperation<bool>(() async {
        if (!_isIdentityStillValid(
          expectedGeneration: startGeneration,
          expectedUserId: expectedUserId,
          expectedHttpEpoch: startHttpEpoch,
        )) {
          throw const SubscriptionStoreException('store_identity_unverified');
        }
        final hasActive = await _restoreHasActiveEntitlementsSdk();
        if (!_isIdentityStillValid(
          expectedGeneration: startGeneration,
          expectedUserId: expectedUserId,
          expectedHttpEpoch: startHttpEpoch,
        )) {
          throw const SubscriptionStoreException('store_identity_unverified');
        }
        _lastRestoreFoundActiveEntitlement = hasActive;
        return hasActive;
      });
    } on SubscriptionStoreException {
      rethrow;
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
    final logoutGeneration = ++_identityGeneration;
    _pendingUserId = null;
    _clearVerifiedIdentity();
    _packagesByStoreId.clear();
    _packagesByIdentifier.clear();
    if (_isBlockedByBrand) return;
    await _enqueueOperation<void>(() async {
      if (!_configured) return;
      try {
        await _logOutSdk();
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
        if (_identityGeneration == logoutGeneration) {
          _clearVerifiedIdentity();
          _packagesByStoreId.clear();
          _packagesByIdentifier.clear();
        }
      }
    });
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
