import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/utils/logger.dart';

/// Excepción controlada para errores de tienda sin filtrar detalles internos.
class SubscriptionStoreException implements Exception {
  const SubscriptionStoreException(this.code);

  final String code;

  @override
  String toString() => 'SubscriptionStoreException($code)';
}

/// Contrato de compra y restauración en tienda (RevenueCat real o Sandbox local).
abstract class SubscriptionPurchaseClient {
  bool get isSandbox;

  Future<void> configure({required String appUserId});

  Future<List<SubscriptionProduct>> fetchOfferings();

  Future<PurchaseOutcome> purchaseProduct(SubscriptionProduct product);

  Future<bool> restorePurchases();

  Future<void> logOut();
}

/// Cliente determinista para desarrollo, demos y pruebas sin credenciales de
/// App Store / Play Console (`REVENUECAT_*_KEY` vacías).
///
/// Intenta leer los planes desde `/medito/v1/billing/products` y usa planes de
/// vista previa mensual/anual si no hay conexión o el catálogo aún está vacío.
class SandboxPurchaseClient implements SubscriptionPurchaseClient {
  SandboxPurchaseClient({
    HttpApiService? httpClient,
    AppBrand? brand,
    bool initialEntitled = false,
    String? initialActiveProductId,
    List<SubscriptionProduct>? fallbackProducts,
  }) : _httpClient = httpClient,
       _brand = brand,
       _entitled = initialEntitled,
       _activeProductId = initialActiveProductId,
       _fallbackProducts = fallbackProducts ?? defaultSandboxProducts;

  static const List<SubscriptionProduct> defaultSandboxProducts = [
    SubscriptionProduct(
      id: 'sandbox_monthly',
      code: 'intronauts_monthly',
      title: 'Mensual',
      description: 'Acceso completo mes a mes',
      billingPeriod: 'monthly',
      storeProductId: 'app.intronauts.membership.monthly',
      displayPrice: '\$149 MXN / mes',
      currency: 'MXN',
      isSandbox: true,
    ),
    SubscriptionProduct(
      id: 'sandbox_annual',
      code: 'intronauts_annual',
      title: 'Anual',
      description: 'Acceso completo durante todo el año',
      billingPeriod: 'annual',
      storeProductId: 'app.intronauts.membership.annual',
      displayPrice: '\$1,199 MXN / año',
      currency: 'MXN',
      isSandbox: true,
    ),
  ];

  final HttpApiService? _httpClient;
  final AppBrand? _brand;
  final List<SubscriptionProduct> _fallbackProducts;

  String? _appUserId;
  bool _entitled;
  String? _activeProductId;

  bool get _isBlockedByBrand => (_brand ?? currentBrand) == AppBrand.casaTibet;

  @override
  bool get isSandbox => true;

  /// Estado local simulado del cliente sandbox. Solo debe usarse cuando
  /// `isSandbox == true` y después de consultar al servidor.
  SubscriptionStatus? get localSandboxStatus {
    if (_isBlockedByBrand || !_entitled) return null;
    return SubscriptionStatus(
      appUserId: _appUserId ?? '',
      isEntitled: true,
      activeEntitlements: const ['member'],
      activeProductId: _activeProductId ?? _fallbackProducts.first.storeProductId,
      status: 'active',
      willRenew: true,
      provider: 'sandbox',
    );
  }

  @override
  Future<void> configure({required String appUserId}) async {
    if (_isBlockedByBrand) return;
    _appUserId = appUserId.trim();
  }

  @override
  Future<List<SubscriptionProduct>> fetchOfferings() async {
    if (_isBlockedByBrand) return const [];

    if (_httpClient != null) {
      try {
        final response = await _httpClient.getRequest(
          HTTPConstants.billingProducts,
        );
        final parsed = SubscriptionProduct.listFromJson(response);
        if (parsed.isNotEmpty) {
          return parsed.map((p) => p.copyWith(isSandbox: true)).toList();
        }
      } catch (e) {
        AppLogger.d(
          'SUBSCRIPTION',
          'Sandbox backend products unavailable, using preview plans: $e',
        );
      }
    }

    return _fallbackProducts.map((p) => p.copyWith(isSandbox: true)).toList();
  }

  @override
  Future<PurchaseOutcome> purchaseProduct(SubscriptionProduct product) async {
    if (_isBlockedByBrand) {
      return PurchaseOutcome.cancelled;
    }
    _entitled = true;
    _activeProductId = product.storeProductId.isNotEmpty
        ? product.storeProductId
        : product.id;
    return PurchaseOutcome.purchased;
  }

  @override
  Future<bool> restorePurchases() async {
    if (_isBlockedByBrand) return false;
    return _entitled;
  }

  @override
  Future<void> logOut() async {
    _appUserId = null;
    _entitled = false;
    _activeProductId = null;
  }
}
