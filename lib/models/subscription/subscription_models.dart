import 'package:equatable/equatable.dart';
import 'package:medito/models/community/community_json.dart';

/// Producto o plan de suscripción disponible para Intronauts.
///
/// Combina los metadatos del backend (`/medito/v1/billing/products`) con el
/// precio localizado devuelto por la tienda (RevenueCat / App Store / Play) o
/// el modo sandbox local.
class SubscriptionProduct extends Equatable {
  const SubscriptionProduct({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.billingPeriod,
    required this.storeProductId,
    required this.displayPrice,
    required this.currency,
    this.isSandbox = false,
  });

  final String id;
  final String code;
  final String title;
  final String description;

  /// Periodo de facturación normalizado: `'monthly'`, `'annual'`, `'weekly'`, etc.
  final String billingPeriod;

  /// Identificador de producto en App Store / Google Play / RevenueCat.
  final String storeProductId;

  /// Precio formateado para mostrar al usuario (p. ej. `'$149 MXN / mes'`).
  final String displayPrice;

  /// Código ISO-4217 de moneda (p. ej. `'MXN'`, `'USD'`).
  final String currency;

  /// Indica si el producto proviene del cliente sandbox sin cobro real.
  final bool isSandbox;

  factory SubscriptionProduct.fromJson(Map<String, dynamic> json) {
    final id =
        jsonNonEmptyString(json['id']) ??
        jsonNonEmptyString(json['membershipId']) ??
        jsonNonEmptyString(json['code']) ??
        jsonNonEmptyString(json['slug']) ??
        jsonNonEmptyString(json['storeProductId']) ??
        jsonNonEmptyString(json['providerProductId']) ??
        jsonNonEmptyString(json['store_product_id']) ??
        '';
    final code =
        jsonNonEmptyString(json['code']) ??
        jsonNonEmptyString(json['slug']) ??
        jsonNonEmptyString(json['id']) ??
        jsonNonEmptyString(json['membershipId']) ??
        id;
    final storeProductId =
        jsonNonEmptyString(json['storeProductId']) ??
        jsonNonEmptyString(json['providerProductId']) ??
        jsonNonEmptyString(json['store_product_id']) ??
        jsonNonEmptyString(json['appleProductId']) ??
        jsonNonEmptyString(json['googleProductId']) ??
        code;
    final currency =
        jsonNonEmptyString(json['currency']) ??
        jsonNonEmptyString(json['currencyCode']) ??
        jsonNonEmptyString(json['currency_code']) ??
        'MXN';
    final billingPeriod =
        jsonNonEmptyString(json['billingPeriod']) ??
        jsonNonEmptyString(json['billing_period']) ??
        jsonNonEmptyString(json['interval']) ??
        'monthly';
    final rawDisplayPrice =
        jsonNonEmptyString(json['displayPrice']) ??
        jsonNonEmptyString(json['display_price']) ??
        jsonNonEmptyString(json['priceString']) ??
        jsonNonEmptyString(json['price_string']);

    final displayPrice =
        rawDisplayPrice ??
        _formatFallbackPrice(
          priceCents: json['priceCents'] ?? json['price_cents'] ?? json['unitAmount'],
          priceAmount: json['price'] ?? json['amount'],
          currency: currency,
        );

    return SubscriptionProduct(
      id: id,
      code: code,
      title: jsonNonEmptyString(json['title']) ?? jsonNonEmptyString(json['name']) ?? code,
      description: jsonString(json['description']) ?? '',
      billingPeriod: billingPeriod,
      storeProductId: storeProductId,
      displayPrice: displayPrice,
      currency: currency,
      isSandbox: jsonBool(json['isSandbox']) || jsonBool(json['is_sandbox']),
    );
  }

  static List<SubscriptionProduct> listFromJson(Object? raw) {
    final List<Map<String, dynamic>> items;
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      items = jsonObjectList(
        map['products'] ?? map['results'] ?? map['items'] ?? map['data'],
      );
    } else {
      items = jsonObjectList(raw);
    }
    return items
        .map(SubscriptionProduct.fromJson)
        .where((product) => product.id.isNotEmpty)
        .toList();
  }

  SubscriptionProduct copyWith({
    String? id,
    String? code,
    String? title,
    String? description,
    String? billingPeriod,
    String? storeProductId,
    String? displayPrice,
    String? currency,
    bool? isSandbox,
  }) {
    return SubscriptionProduct(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      storeProductId: storeProductId ?? this.storeProductId,
      displayPrice: displayPrice ?? this.displayPrice,
      currency: currency ?? this.currency,
      isSandbox: isSandbox ?? this.isSandbox,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'title': title,
    'description': description,
    'billingPeriod': billingPeriod,
    'storeProductId': storeProductId,
    'displayPrice': displayPrice,
    'currency': currency,
    'isSandbox': isSandbox,
  };

  @override
  List<Object?> get props => [
    id,
    code,
    title,
    description,
    billingPeriod,
    storeProductId,
    displayPrice,
    currency,
    isSandbox,
  ];
}

String _formatFallbackPrice({
  Object? priceCents,
  Object? priceAmount,
  required String currency,
}) {
  if (priceCents is num && priceCents > 0) {
    final amount = priceCents / 100.0;
    final formatted = amount.truncateToDouble() == amount
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    return '\$$formatted $currency';
  }
  if (priceAmount is num && priceAmount > 0) {
    final formatted = priceAmount.truncateToDouble() == priceAmount
        ? priceAmount.toInt().toString()
        : priceAmount.toStringAsFixed(2);
    return '\$$formatted $currency';
  }
  return '';
}

/// Estado de suscripción y derechos de acceso reportado por el servidor
/// (`GET /medito/v1/billing/subscription`).
class SubscriptionStatus extends Equatable {
  const SubscriptionStatus({
    this.appUserId = '',
    this.isEntitled = false,
    this.activeEntitlements = const <String>[],
    this.activeProductId,
    this.status = 'inactive',
    this.expiresAt,
    this.willRenew = false,
    this.provider = 'none',
  });

  static const SubscriptionStatus inactive = SubscriptionStatus();

  final String appUserId;
  final bool isEntitled;
  final List<String> activeEntitlements;
  final String? activeProductId;
  final String status;
  final DateTime? expiresAt;
  final bool willRenew;
  final String provider;

  factory SubscriptionStatus.fromJson(Map<String, dynamic> rawJson) {
    final nested = rawJson['subscription'];
    final json = nested is Map
        ? Map<String, dynamic>.from(nested)
        : rawJson;

    final appUserId =
        jsonNonEmptyString(json['appUserId']) ??
        jsonNonEmptyString(json['app_user_id']) ??
        jsonNonEmptyString(json['userId']) ??
        jsonNonEmptyString(json['user_id']) ??
        jsonNonEmptyString(rawJson['appUserId']) ??
        jsonNonEmptyString(rawJson['app_user_id']) ??
        '';

    final rawEntitlements =
        json['activeEntitlements'] ??
        json['active_entitlements'] ??
        json['entitlements'];
    final activeEntitlements = rawEntitlements is List
        ? rawEntitlements
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    final status =
        jsonNonEmptyString(json['status']) ??
        (activeEntitlements.isNotEmpty ? 'active' : 'inactive');

    final explicitEntitled =
        json['isEntitled'] ??
        json['is_entitled'] ??
        json['entitled'] ??
        json['active'];
    final isEntitled = explicitEntitled is bool
        ? explicitEntitled
        : (activeEntitlements.isNotEmpty ||
              status == 'active' ||
              status == 'trialing' ||
              status == 'grace_period');

    final activeProductId =
        jsonNonEmptyString(json['activeProductId']) ??
        jsonNonEmptyString(json['active_product_id']) ??
        jsonNonEmptyString(json['productId']) ??
        jsonNonEmptyString(json['product_id']);

    final expiresAt =
        jsonDate(json['expiresAt']) ??
        jsonDate(json['expires_at']) ??
        jsonDate(json['currentPeriodEnd']) ??
        jsonDate(json['current_period_end']);

    final willRenew =
        jsonBool(json['willRenew']) || jsonBool(json['will_renew']);

    final provider =
        jsonNonEmptyString(json['provider']) ??
        (isEntitled ? 'revenuecat' : 'none');

    return SubscriptionStatus(
      appUserId: appUserId,
      isEntitled: isEntitled,
      activeEntitlements: activeEntitlements,
      activeProductId: activeProductId,
      status: status,
      expiresAt: expiresAt,
      willRenew: willRenew,
      provider: provider,
    );
  }

  SubscriptionStatus copyWith({
    String? appUserId,
    bool? isEntitled,
    List<String>? activeEntitlements,
    String? activeProductId,
    bool clearActiveProductId = false,
    String? status,
    DateTime? expiresAt,
    bool clearExpiresAt = false,
    bool? willRenew,
    String? provider,
  }) {
    return SubscriptionStatus(
      appUserId: appUserId ?? this.appUserId,
      isEntitled: isEntitled ?? this.isEntitled,
      activeEntitlements: activeEntitlements ?? this.activeEntitlements,
      activeProductId: clearActiveProductId
          ? null
          : (activeProductId ?? this.activeProductId),
      status: status ?? this.status,
      expiresAt: clearExpiresAt ? null : (expiresAt ?? this.expiresAt),
      willRenew: willRenew ?? this.willRenew,
      provider: provider ?? this.provider,
    );
  }

  Map<String, dynamic> toJson() => {
    'appUserId': appUserId,
    'isEntitled': isEntitled,
    'activeEntitlements': activeEntitlements,
    'activeProductId': activeProductId,
    'status': status,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
    'willRenew': willRenew,
    'provider': provider,
  };

  @override
  List<Object?> get props => [
    appUserId,
    isEntitled,
    activeEntitlements,
    activeProductId,
    status,
    expiresAt,
    willRenew,
    provider,
  ];
}

/// Máquina de estados explícita para acciones de compra y restauración.
enum PurchaseActionState {
  idle,
  loading,
  purchasing,
  restoring,
  purchased,
  restored,
  cancelled,
  pending,
  error,
}

/// Resultado tipado de un intento de compra en tienda o sandbox.
sealed class PurchaseOutcome extends Equatable {
  const PurchaseOutcome();

  static const PurchaseOutcome purchased = PurchaseOutcomePurchased();
  static const PurchaseOutcome cancelled = PurchaseOutcomeCancelled();
  static const PurchaseOutcome pending = PurchaseOutcomePending();

  const factory PurchaseOutcome.failed(String message) = PurchaseOutcomeFailed;

  bool get isPurchased => this is PurchaseOutcomePurchased;
  bool get isCancelled => this is PurchaseOutcomeCancelled;
  bool get isPending => this is PurchaseOutcomePending;
  bool get isFailed => this is PurchaseOutcomeFailed;

  String? get errorMessage => switch (this) {
    PurchaseOutcomeFailed(:final message) => message,
    _ => null,
  };
}

final class PurchaseOutcomePurchased extends PurchaseOutcome {
  const PurchaseOutcomePurchased();

  @override
  List<Object?> get props => const ['purchased'];
}

final class PurchaseOutcomeCancelled extends PurchaseOutcome {
  const PurchaseOutcomeCancelled();

  @override
  List<Object?> get props => const ['cancelled'];
}

final class PurchaseOutcomePending extends PurchaseOutcome {
  const PurchaseOutcomePending();

  @override
  List<Object?> get props => const ['pending'];
}

final class PurchaseOutcomeFailed extends PurchaseOutcome {
  const PurchaseOutcomeFailed(this.message);

  final String message;

  @override
  List<Object?> get props => ['failed', message];
}
