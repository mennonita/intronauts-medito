import 'package:flutter/foundation.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/subscription/purchase_client.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/utils/logger.dart';

/// Determina si la app puede mostrar el paywall o flujos de suscripción.
///
/// Cumplimiento Apple / Google México: devuelve `false` SIEMPRE para
/// [AppBrand.casaTibet], sin importar las banderas del servidor ni el modo
/// sandbox. Para Intronauts devuelve `true` cuando `features.subscriptions`
/// está activo o cuando la compilación corre en modo sandbox local.
bool canShowPaywall({
  AppBrand? brand,
  required CommunityFeatures features,
  bool? isSandbox,
}) {
  final effectiveBrand = brand ?? currentBrand;
  if (effectiveBrand == AppBrand.casaTibet) {
    return false;
  }
  final sandbox = isSandbox ?? !hasRevenueCatCredentials(brand: effectiveBrand);
  return features.subscriptions || sandbox;
}

/// Servicio de suscripciones orientado a la verdad del servidor/webhook.
///
/// - En [AppBrand.casaTibet] se bloquea por completo (cero consultas de cobro,
///   cero planes y cero compras/restauraciones).
/// - Tras cualquier compra exitosa o restauración en tienda, SIEMPRE consulta
///   `GET /medito/v1/billing/subscription` para refrescar los derechos reales
///   desde el backend y notifica a los proveedores dependientes.
class SubscriptionService {
  SubscriptionService({
    required HttpApiService httpClient,
    required SubscriptionPurchaseClient purchaseClient,
    AppBrand? brand,
    VoidCallback? onEntitlementsChanged,
  }) : _httpClient = httpClient,
       _purchaseClient = purchaseClient,
       brand = brand ?? currentBrand,
       _onEntitlementsChanged = onEntitlementsChanged;

  final HttpApiService _httpClient;
  final SubscriptionPurchaseClient _purchaseClient;
  final AppBrand brand;
  final VoidCallback? _onEntitlementsChanged;

  String _activeUserId = '';
  int _accountEpoch = 0;
  int _statusFetchSeq = 0;
  int _lastCommittedStatusSeq = 0;
  SubscriptionStatus _currentStatus = SubscriptionStatus.inactive;
  SubscriptionStatus? _sandboxFallbackStatus;

  /// Verdadero si la marca actual prohíbe cualquier flujo de suscripción.
  bool get isBlockedByBrand => brand == AppBrand.casaTibet;

  /// Verdadero cuando las compras corren contra el cliente sandbox local.
  bool get isSandbox => !isBlockedByBrand && _purchaseClient.isSandbox;

  /// Último estado conocido (actualizado tras cada `fetchStatus`, `purchase` o `restore`).
  SubscriptionStatus get currentStatus =>
      isBlockedByBrand ? SubscriptionStatus.inactive : _currentStatus;

  /// Alias explícito del último estado confirmado y retenido por el servicio.
  SubscriptionStatus get lastStatus => currentStatus;

  /// Invalida síncronamente el estado en caché y la secuencia de `fetchStatus`
  /// cuando cambia la cuenta o la sesión HTTP, impidiendo que respuestas en
  /// vuelo de la sesión anterior contaminen `_currentStatus`.
  void invalidateForAccountSwitch() {
    _accountEpoch++;
    _activeUserId = '';
    _lastCommittedStatusSeq = ++_statusFetchSeq;
    _sandboxFallbackStatus = null;
    _currentStatus = SubscriptionStatus.inactive;
    final client = _purchaseClient;
    if (client is RevenueCatPurchaseClient) {
      client.invalidateSessionIdentity();
    }
  }

  Future<void> configure({required String appUserId}) async {
    if (isBlockedByBrand) return;
    final normalized = appUserId.trim();
    if (normalized != _activeUserId) {
      _accountEpoch++;
      _activeUserId = normalized;
      _lastCommittedStatusSeq = ++_statusFetchSeq;
      _sandboxFallbackStatus = null;
      _currentStatus = SubscriptionStatus.inactive;
    }
    await _purchaseClient.configure(appUserId: normalized);
  }

  /// Consulta el estado autoritativo en `GET /medito/v1/billing/subscription`.
  Future<SubscriptionStatus> fetchStatus() async {
    if (isBlockedByBrand) {
      _currentStatus = SubscriptionStatus.inactive;
      return SubscriptionStatus.inactive;
    }

    final fetchSeq = ++_statusFetchSeq;
    final startEpoch = _accountEpoch;
    final startUserId = _activeUserId;

    SubscriptionStatus? serverStatus;
    try {
      final response = await _httpClient.getRequest(
        HTTPConstants.billingSubscription,
      );
      serverStatus = SubscriptionStatus.fromJson(response);
    } catch (e) {
      AppLogger.w(
        'SUBSCRIPTION',
        'Failed to refresh server subscription status: $e',
      );
    }

    // Descarta respuestas fuera de orden o pertenecientes a otra cuenta/sesión
    // antes de tocar `_currentStatus`.
    if (startEpoch != _accountEpoch ||
        startUserId != _activeUserId ||
        fetchSeq < _lastCommittedStatusSeq) {
      return currentStatus;
    }

    final SubscriptionStatus resolved;
    if (serverStatus != null && serverStatus.isEntitled) {
      resolved = serverStatus;
    } else if (isSandbox) {
      final localSandbox = _resolveSandboxEntitlement();
      if (localSandbox != null && localSandbox.isEntitled) {
        resolved = localSandbox;
      } else {
        resolved = serverStatus ?? SubscriptionStatus.inactive;
      }
    } else {
      resolved = serverStatus ?? SubscriptionStatus.inactive;
    }

    _lastCommittedStatusSeq = fetchSeq;
    _currentStatus = resolved;
    return resolved;
  }

  /// Obtiene los planes de `GET /medito/v1/billing/products` y los enriquece
  /// con los precios localizados de la tienda cuando están disponibles.
  Future<List<SubscriptionProduct>> fetchProducts() async {
    if (isBlockedByBrand) {
      return const [];
    }

    List<SubscriptionProduct> backendProducts = const [];
    try {
      final response = await _httpClient.getRequest(
        HTTPConstants.billingProducts,
      );
      backendProducts = SubscriptionProduct.listFromJson(response);
    } catch (e) {
      AppLogger.d(
        'SUBSCRIPTION',
        'Backend billing products unavailable, falling back to store offerings: $e',
      );
    }

    List<SubscriptionProduct> storeOfferings = const [];
    try {
      storeOfferings = await _purchaseClient.fetchOfferings();
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'Store offerings unavailable: $e');
    }

    if (backendProducts.isEmpty) {
      return storeOfferings;
    }
    if (storeOfferings.isEmpty) {
      return isSandbox
          ? backendProducts.map((p) => p.copyWith(isSandbox: true)).toList()
          : backendProducts;
    }

    final storeByStoreId = <String, SubscriptionProduct>{};
    final storeByCode = <String, SubscriptionProduct>{};
    for (final offering in storeOfferings) {
      if (offering.storeProductId.isNotEmpty) {
        storeByStoreId[offering.storeProductId] = offering;
      }
      if (offering.code.isNotEmpty) {
        storeByCode[offering.code] = offering;
      }
      if (offering.id.isNotEmpty) {
        storeByCode[offering.id] = offering;
      }
    }

    return backendProducts.map((backend) {
      final matched =
          storeByStoreId[backend.storeProductId] ??
          storeByCode[backend.code] ??
          storeByCode[backend.id];
      if (matched == null) {
        return isSandbox ? backend.copyWith(isSandbox: true) : backend;
      }
      return backend.copyWith(
        displayPrice: matched.displayPrice.isNotEmpty
            ? matched.displayPrice
            : backend.displayPrice,
        currency: matched.currency.isNotEmpty
            ? matched.currency
            : backend.currency,
        isSandbox: matched.isSandbox || isSandbox,
      );
    }).toList();
  }

  /// Ejecuta la compra en tienda y, si se confirma, refresca obligatoriamente
  /// el estado autoritativo desde el servidor.
  Future<PurchaseOutcome> purchase(SubscriptionProduct product) async {
    if (isBlockedByBrand) {
      return PurchaseOutcome.cancelled;
    }

    final startEpoch = _accountEpoch;
    final startUserId = _activeUserId;

    final PurchaseOutcome outcome;
    try {
      outcome = await _purchaseClient.purchaseProduct(product);
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'Unexpected purchase client failure: $e');
      return const PurchaseOutcome.failed('purchase_failed');
    }

    if (startEpoch != _accountEpoch || startUserId != _activeUserId) {
      return PurchaseOutcome.cancelled;
    }

    if (outcome.isPurchased) {
      if (isSandbox) {
        _sandboxFallbackStatus = SubscriptionStatus(
          appUserId: _activeUserId,
          isEntitled: true,
          activeEntitlements: const ['member'],
          activeProductId: product.storeProductId.isNotEmpty
              ? product.storeProductId
              : product.id,
          status: 'active',
          willRenew: true,
          provider: 'sandbox',
        );
      }

      // Fuente de verdad: siempre refrescar estado en servidor tras compra.
      await fetchStatus();
      if (startEpoch == _accountEpoch && startUserId == _activeUserId) {
        _onEntitlementsChanged?.call();
      }
    }

    return outcome;
  }

  /// Restaura compras previas en tienda y refresca obligatoriamente el estado
  /// autoritativo desde el servidor.
  Future<bool> restore() async {
    if (isBlockedByBrand) {
      return false;
    }

    final startEpoch = _accountEpoch;
    final startUserId = _activeUserId;
    final restoredInStore = await _purchaseClient.restorePurchases();

    if (startEpoch != _accountEpoch || startUserId != _activeUserId) {
      return false;
    }

    if (isSandbox && restoredInStore && _sandboxFallbackStatus == null) {
      _sandboxFallbackStatus =
          _resolveSandboxClientStatus() ??
          SubscriptionStatus(
            appUserId: _activeUserId,
            isEntitled: true,
            activeEntitlements: const ['member'],
            status: 'active',
            willRenew: true,
            provider: 'sandbox',
          );
    }

    // Fuente de verdad: siempre consultar al servidor tras restaurar.
    final refreshedStatus = await fetchStatus();
    if (startEpoch != _accountEpoch || startUserId != _activeUserId) {
      return false;
    }

    if (refreshedStatus.isEntitled || restoredInStore) {
      _onEntitlementsChanged?.call();
    }

    return refreshedStatus.isEntitled;
  }

  Future<void> logOut() async {
    if (isBlockedByBrand) return;
    invalidateForAccountSwitch();
    await _purchaseClient.logOut();
  }

  SubscriptionStatus? _resolveSandboxEntitlement() {
    if (!isSandbox) return null;
    return _sandboxFallbackStatus ?? _resolveSandboxClientStatus();
  }

  SubscriptionStatus? _resolveSandboxClientStatus() {
    final client = _purchaseClient;
    if (client is SandboxPurchaseClient) {
      return client.localSandboxStatus;
    }
    return null;
  }
}
