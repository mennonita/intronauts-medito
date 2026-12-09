import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/meditation/track_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/services/subscription/purchase_client.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/services/subscription/subscription_service.dart';
import 'package:medito/utils/logger.dart';

export 'package:medito/services/subscription/subscription_service.dart'
    show canShowPaywall;

/// Marca efectiva para el subsistema de suscripciones (inyectable en pruebas).
final subscriptionBrandProvider = Provider<AppBrand>((ref) => currentBrand);

/// Proveedor del cliente de tienda: RevenueCat real si hay credenciales para
/// Intronauts, o [SandboxPurchaseClient] en modo prueba / desarrollo.
/// Para Casa Tíbet devuelve un cliente inerte que nunca inicializa SDKs de pago.
final subscriptionPurchaseClientProvider = Provider<SubscriptionPurchaseClient>(
  (ref) {
    final brand = ref.watch(subscriptionBrandProvider);
    if (brand == AppBrand.casaTibet) {
      return SandboxPurchaseClient(brand: AppBrand.casaTibet);
    }
    if (hasRevenueCatCredentials(brand: brand)) {
      return RevenueCatPurchaseClient(brand: brand);
    }
    return SandboxPurchaseClient(
      httpClient: ref.watch(httpApiServiceProvider),
      brand: brand,
    );
  },
);

/// Servicio principal de suscripciones con refresco obligatorio contra backend.
final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  final brand = ref.watch(subscriptionBrandProvider);
  final httpClient = ref.watch(httpApiServiceProvider);
  final purchaseClient = ref.watch(subscriptionPurchaseClientProvider);

  return SubscriptionService(
    httpClient: httpClient,
    purchaseClient: purchaseClient,
    brand: brand,
    onEntitlementsChanged: () {
      if (!ref.mounted) return;
      ref.invalidate(meProvider);
      ref.invalidate(tracksProvider);
    },
  );
});

/// Estado reactivo de la pantalla de membresía y entitlements de Intronauts.
class SubscriptionState extends Equatable {
  const SubscriptionState({
    this.status = SubscriptionStatus.inactive,
    this.products = const <SubscriptionProduct>[],
    this.actionState = PurchaseActionState.idle,
    this.isSandbox = false,
    this.errorMessage,
    this.selectedProductId,
    this.restoreFoundNone = false,
    this.actionSequence = 0,
  });

  const SubscriptionState.inactive({this.isSandbox = false})
    : status = SubscriptionStatus.inactive,
      products = const <SubscriptionProduct>[],
      actionState = PurchaseActionState.idle,
      errorMessage = null,
      selectedProductId = null,
      restoreFoundNone = false,
      actionSequence = 0;

  final SubscriptionStatus status;
  final List<SubscriptionProduct> products;
  final PurchaseActionState actionState;
  final bool isSandbox;
  final String? errorMessage;
  final String? selectedProductId;

  /// `true` cuando la última restauración terminó correctamente pero la tienda
  /// y el servidor no reportaron compras activas.
  final bool restoreFoundNone;

  /// Contador monotónico que incrementa al finalizar cada compra o restauración
  /// para disparar avisos en UI incluso si el resultado se repite.
  final int actionSequence;

  bool get isEntitled => status.isEntitled;

  bool get isBusy =>
      actionState == PurchaseActionState.loading ||
      actionState == PurchaseActionState.purchasing ||
      actionState == PurchaseActionState.restoring;

  SubscriptionProduct? get selectedProduct {
    if (products.isEmpty) return null;
    if (selectedProductId == null) return products.first;
    for (final product in products) {
      if (product.id == selectedProductId) return product;
    }
    return products.first;
  }

  SubscriptionState copyWith({
    SubscriptionStatus? status,
    List<SubscriptionProduct>? products,
    PurchaseActionState? actionState,
    bool? isSandbox,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? selectedProductId,
    bool clearSelectedProductId = false,
    bool? restoreFoundNone,
    int? actionSequence,
  }) {
    return SubscriptionState(
      status: status ?? this.status,
      products: products ?? this.products,
      actionState: actionState ?? this.actionState,
      isSandbox: isSandbox ?? this.isSandbox,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      selectedProductId: clearSelectedProductId
          ? null
          : (selectedProductId ?? this.selectedProductId),
      restoreFoundNone: restoreFoundNone ?? this.restoreFoundNone,
      actionSequence: actionSequence ?? this.actionSequence,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    actionState,
    isSandbox,
    errorMessage,
    selectedProductId,
    restoreFoundNone,
    actionSequence,
  ];
}

/// Controlador Riverpod de suscripciones, compras y restauración.
class SubscriptionNotifier extends AsyncNotifier<SubscriptionState> {
  @override
  Future<SubscriptionState> build() async {
    // Vincula el estado de suscripción al usuario activo (limpia al cambiar/borrar cuenta).
    final watchedUserId = ref.watch(
      meProvider.select((state) => state.value?.id.trim() ?? ''),
    );
    final service = ref.watch(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      return const SubscriptionState.inactive(isSandbox: false);
    }

    if (watchedUserId.isNotEmpty) {
      await service.configure(appUserId: watchedUserId);
    }

    final status = await service.fetchStatus();
    final products = await service.fetchProducts();

    return SubscriptionState(
      status: status,
      products: products,
      actionState: PurchaseActionState.idle,
      isSandbox: service.isSandbox,
      selectedProductId: products.isNotEmpty ? products.first.id : null,
    );
  }

  String _readCurrentUserId() {
    try {
      return ref.read(meProvider).value?.id.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  void selectProduct(String productId) {
    final current = state.value;
    if (current == null || current.isBusy) return;
    if (current.selectedProductId == productId) return;
    if (!current.products.any((p) => p.id == productId)) return;

    state = AsyncData(
      current.copyWith(
        selectedProductId: productId,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );
  }

  Future<void> refresh() async {
    final service = ref.read(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      state = const AsyncData(SubscriptionState.inactive(isSandbox: false));
      return;
    }

    final previous = state.value;
    if (previous != null) {
      state = AsyncData(
        previous.copyWith(
          actionState: PurchaseActionState.loading,
          clearErrorMessage: true,
          restoreFoundNone: false,
        ),
      );
    }

    try {
      final userId = _readCurrentUserId();
      if (userId.isNotEmpty) {
        await service.configure(appUserId: userId);
      }

      final status = await service.fetchStatus();
      final products = await service.fetchProducts();
      if (!ref.mounted) return;

      final selectedStillValid =
          previous?.selectedProductId != null &&
          products.any((p) => p.id == previous!.selectedProductId);
      final selectedId = selectedStillValid
          ? previous!.selectedProductId
          : (products.isNotEmpty ? products.first.id : null);

      state = AsyncData(
        (previous ?? const SubscriptionState()).copyWith(
          status: status,
          products: products,
          actionState: PurchaseActionState.idle,
          isSandbox: service.isSandbox,
          selectedProductId: selectedId,
          clearSelectedProductId: selectedId == null,
          clearErrorMessage: true,
          restoreFoundNone: false,
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.w('SUBSCRIPTION', 'Error refreshing subscription state: $e');
      if (!ref.mounted) return;
      if (previous != null) {
        state = AsyncData(
          previous.copyWith(
            actionState: PurchaseActionState.error,
            errorMessage: 'refresh_failed',
            actionSequence: previous.actionSequence + 1,
          ),
        );
      } else {
        state = AsyncError(e, stackTrace);
      }
    }
  }

  Future<PurchaseOutcome> purchaseSelected() async {
    final service = ref.read(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      return PurchaseOutcome.cancelled;
    }

    final current = state.value;
    if (current == null || current.isBusy) {
      return PurchaseOutcome.cancelled;
    }

    final product = current.selectedProduct;
    if (product == null) {
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'no_product_selected',
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return const PurchaseOutcome.failed('no_product_selected');
    }

    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.purchasing,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );

    // Confirma identidad activa en la tienda antes de comprar (evita atribución a cuenta anterior).
    final activeUserId = _readCurrentUserId();
    if (activeUserId.isNotEmpty) {
      await service.configure(appUserId: activeUserId);
    }

    final outcome = await service.purchase(product);
    if (!ref.mounted) return outcome;

    final refreshedStatus = service.currentStatus;
    final nextSequence = current.actionSequence + 1;

    switch (outcome) {
      case PurchaseOutcomePurchased():
        ref.invalidate(meProvider);
        ref.invalidate(tracksProvider);
        // Si el webhook aún no confirma el acceso en el servidor, mostramos estado pendiente.
        final effectiveAction = refreshedStatus.isEntitled
            ? PurchaseActionState.purchased
            : PurchaseActionState.pending;
        state = AsyncData(
          current.copyWith(
            status: refreshedStatus,
            actionState: effectiveAction,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
      case PurchaseOutcomeCancelled():
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.cancelled,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
      case PurchaseOutcomePending():
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.pending,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
      case PurchaseOutcomeFailed(:final message):
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.error,
            errorMessage: message,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
    }

    return outcome;
  }

  Future<bool> restorePurchases() async {
    final service = ref.read(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      return false;
    }

    final current = state.value;
    if (current == null || current.isBusy) {
      return false;
    }

    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.restoring,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );

    final activeUserId = _readCurrentUserId();
    if (activeUserId.isNotEmpty) {
      await service.configure(appUserId: activeUserId);
    }

    try {
      final restored = await service.restore();
      if (!ref.mounted) return restored;

      final refreshedStatus = service.currentStatus;
      final nextSequence = current.actionSequence + 1;

      if (restored || refreshedStatus.isEntitled) {
        ref.invalidate(meProvider);
        ref.invalidate(tracksProvider);
        state = AsyncData(
          current.copyWith(
            status: refreshedStatus,
            actionState: PurchaseActionState.restored,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
        return true;
      }

      state = AsyncData(
        current.copyWith(
          status: refreshedStatus,
          actionState: PurchaseActionState.idle,
          clearErrorMessage: true,
          restoreFoundNone: true,
          actionSequence: nextSequence,
        ),
      );
      return false;
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'Restore purchases failed: $e');
      if (!ref.mounted) return false;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'restore_failed',
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return false;
    }
  }
}

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, SubscriptionState>(
      SubscriptionNotifier.new,
    );

/// Verdadero solo para usuarios con membresía activa en Intronauts.
final isEntitledMemberProvider = Provider<bool>((ref) {
  if (ref.watch(subscriptionBrandProvider) == AppBrand.casaTibet) {
    return false;
  }
  return ref.watch(subscriptionProvider).value?.status.isEntitled ?? false;
});
