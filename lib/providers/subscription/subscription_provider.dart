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
    final httpClient = ref.watch(httpApiServiceProvider);
    if (hasRevenueCatCredentials(brand: brand)) {
      return RevenueCatPurchaseClient(
        brand: brand,
        httpSessionEpochProvider: () => httpClient.authEpoch,
      );
    }
    return SandboxPurchaseClient(httpClient: httpClient, brand: brand);
  },
);

/// Reloj inyectable para expiración de compras/restauraciones pendientes.
final subscriptionClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

class _EntitlementSyncSignal {
  int count = 0;
}

final _entitlementSyncSignalProvider = Provider<_EntitlementSyncSignal>(
  (_) => _EntitlementSyncSignal(),
);

/// Bloqueo síncrono de rotación de sesión HTTP para impedir que compras o
/// restauraciones reconfiguren RevenueCat con un `meProvider` en caché de la
/// cuenta anterior antes de que `/me` confirme la nueva sesión.
class SubscriptionSessionRotationLock {
  int? _pausedAtHttpEpoch;
  int? _confirmedHttpEpoch;

  bool isPausedFor(int currentHttpEpoch) {
    final pausedEpoch = _pausedAtHttpEpoch;
    if (pausedEpoch == null) return false;
    final confirmedEpoch = _confirmedHttpEpoch;
    if (confirmedEpoch != null && confirmedEpoch >= currentHttpEpoch) {
      return false;
    }
    return currentHttpEpoch >= pausedEpoch;
  }

  void pauseForEpoch(int httpEpoch) {
    _pausedAtHttpEpoch = httpEpoch;
    if (_confirmedHttpEpoch != null && _confirmedHttpEpoch! < httpEpoch) {
      _confirmedHttpEpoch = null;
    }
  }

  void confirmForEpoch(int httpEpoch) {
    if (_confirmedHttpEpoch == null || httpEpoch > _confirmedHttpEpoch!) {
      _confirmedHttpEpoch = httpEpoch;
    }
    if (_pausedAtHttpEpoch != null && httpEpoch >= _pausedAtHttpEpoch!) {
      _pausedAtHttpEpoch = null;
    }
  }
}

final subscriptionSessionRotationLockProvider =
    Provider<SubscriptionSessionRotationLock>(
      (_) => SubscriptionSessionRotationLock(),
    );

/// Servicio principal de suscripciones con refresco obligatorio contra backend.
final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  final brand = ref.watch(subscriptionBrandProvider);
  final httpClient = ref.watch(httpApiServiceProvider);
  final purchaseClient = ref.watch(subscriptionPurchaseClientProvider);
  final syncSignal = ref.watch(_entitlementSyncSignalProvider);

  return SubscriptionService(
    httpClient: httpClient,
    purchaseClient: purchaseClient,
    brand: brand,
    onEntitlementsChanged: () {
      syncSignal.count++;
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
    this.pendingUserId,
    this.restoreFoundNone = false,
    this.actionSequence = 0,
  });

  const SubscriptionState.inactive({this.isSandbox = false})
    : status = SubscriptionStatus.inactive,
      products = const <SubscriptionProduct>[],
      actionState = PurchaseActionState.idle,
      errorMessage = null,
      selectedProductId = null,
      pendingUserId = null,
      restoreFoundNone = false,
      actionSequence = 0;

  final SubscriptionStatus status;
  final List<SubscriptionProduct> products;
  final PurchaseActionState actionState;
  final bool isSandbox;
  final String? errorMessage;
  final String? selectedProductId;

  /// Identificador de cuenta al que pertenece un estado [PurchaseActionState.pending].
  final String? pendingUserId;

  /// `true` cuando la última restauración terminó correctamente pero la tienda
  /// y el servidor no reportaron compras activas.
  final bool restoreFoundNone;

  /// Contador monotónico que incrementa al finalizar cada compra o restauración
  /// para disparar avisos en UI incluso si el resultado se repite.
  final int actionSequence;

  bool get isEntitled => status.isEntitled;

  bool hasPendingFor(String userId) {
    final normalized = userId.trim();
    return actionState == PurchaseActionState.pending &&
        normalized.isNotEmpty &&
        pendingUserId == normalized;
  }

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
    String? pendingUserId,
    bool clearPendingUserId = false,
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
      pendingUserId: clearPendingUserId
          ? null
          : (pendingUserId ?? this.pendingUserId),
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
    pendingUserId,
    restoreFoundNone,
    actionSequence,
  ];
}

/// Controlador Riverpod de suscripciones, compras y restauración.
class SubscriptionNotifier extends AsyncNotifier<SubscriptionState> {
  static const Duration pendingTimeout = Duration(minutes: 15);

  String? _pendingUserId;
  bool _pendingFromRestore = false;
  DateTime? _pendingStartedAt;
  String? _lastConfiguredUserId;
  int _pendingEpoch = 0;
  int _refreshSeq = 0;
  int _lastCompletedRefreshSeq = 0;

  static bool _isTerminalFailureStatus(SubscriptionStatus status) {
    if (status.isEntitled) return false;
    final normalized = status.status.trim().toLowerCase();
    return normalized == 'expired' ||
        normalized == 'revoked' ||
        normalized == 'cancelled' ||
        normalized == 'canceled' ||
        normalized == 'billing_issue' ||
        normalized == 'failed' ||
        normalized == 'refunded';
  }

  void _clearPendingTracking() {
    _pendingEpoch++;
    _pendingUserId = null;
    _pendingFromRestore = false;
    _pendingStartedAt = null;
  }

  void _setPendingTracking(String userId, {required bool fromRestore}) {
    _pendingEpoch++;
    _pendingUserId = userId;
    _pendingFromRestore = fromRestore;
    _pendingStartedAt = ref.read(subscriptionClockProvider)();
  }

  bool _isPendingActiveFor(String userId) {
    final normalized = userId.trim();
    return normalized.isNotEmpty && _pendingUserId == normalized;
  }

  bool _isPendingExpired() {
    final startedAt = _pendingStartedAt;
    if (startedAt == null) return false;
    return ref.read(subscriptionClockProvider)().difference(startedAt) >=
        pendingTimeout;
  }

  bool _isStoreIdentityVerified(
    SubscriptionPurchaseClient purchaseClient,
    String expectedUserId,
  ) {
    final normalized = expectedUserId.trim();
    if (normalized.isEmpty) return false;
    if (purchaseClient is RevenueCatPurchaseClient) {
      return purchaseClient.isIdentityVerifiedFor(normalized);
    }
    return true;
  }

  @override
  Future<SubscriptionState> build() async {
    final rotationLock = ref.watch(subscriptionSessionRotationLockProvider);
    ref.listen(meProvider, (_, next) {
      final nextId = next.value?.id.trim() ?? '';
      if (!next.isLoading && !next.hasError && nextId.isNotEmpty) {
        final currentEpoch = _readHttpAuthEpoch();
        if (rotationLock.isPausedFor(currentEpoch)) {
          rotationLock.confirmForEpoch(currentEpoch);
          ref.invalidateSelf();
        }
      }
    });

    // Vincula el estado de suscripción al usuario activo (limpia al cambiar/borrar cuenta).
    final watchedUserId = ref.watch(
      meProvider.select((state) => state.value?.id.trim() ?? ''),
    );
    final service = ref.watch(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      return const SubscriptionState.inactive(isSandbox: false);
    }

    final buildHttpEpoch = _readHttpAuthEpoch();
    if (rotationLock.isPausedFor(buildHttpEpoch)) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      final products = await service.fetchProducts();
      return SubscriptionState(
        status: SubscriptionStatus.inactive,
        products: products,
        actionState: PurchaseActionState.idle,
        isSandbox: service.isSandbox,
        selectedProductId: products.isNotEmpty ? products.first.id : null,
      );
    }

    if (_lastConfiguredUserId != null &&
        _lastConfiguredUserId != watchedUserId) {
      _clearPendingTracking();
      service.invalidateForAccountSwitch();
    }

    if (watchedUserId.isEmpty) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      await service.logOut();
      final products = await service.fetchProducts();
      return SubscriptionState(
        status: SubscriptionStatus.inactive,
        products: products,
        actionState: PurchaseActionState.idle,
        isSandbox: service.isSandbox,
        selectedProductId: products.isNotEmpty ? products.first.id : null,
      );
    }

    if (_pendingUserId != null && _pendingUserId != watchedUserId) {
      _clearPendingTracking();
    }

    await service.configure(appUserId: watchedUserId);
    if (rotationLock.isPausedFor(_readHttpAuthEpoch()) ||
        _readHttpAuthEpoch() != buildHttpEpoch) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      final products = await service.fetchProducts();
      return SubscriptionState(
        status: SubscriptionStatus.inactive,
        products: products,
        actionState: PurchaseActionState.idle,
        isSandbox: service.isSandbox,
        selectedProductId: products.isNotEmpty ? products.first.id : null,
      );
    }
    _lastConfiguredUserId = watchedUserId;

    final status = await service.fetchStatus();
    final products = await service.fetchProducts();
    if (rotationLock.isPausedFor(_readHttpAuthEpoch()) ||
        _readHttpAuthEpoch() != buildHttpEpoch) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      return SubscriptionState(
        status: SubscriptionStatus.inactive,
        products: products,
        actionState: PurchaseActionState.idle,
        isSandbox: service.isSandbox,
        selectedProductId: products.isNotEmpty ? products.first.id : null,
      );
    }
    _lastCompletedRefreshSeq = ++_refreshSeq;

    final previous = state.value;
    final previousSequence = previous?.actionSequence ?? 0;
    final wasPendingForUser = _isPendingActiveFor(watchedUserId);

    PurchaseActionState actionState = PurchaseActionState.idle;
    String? pendingUserId;
    String? errorMessage;
    var actionSequence = previousSequence;

    if (status.isEntitled) {
      if (wasPendingForUser) {
        actionState = _pendingFromRestore
            ? PurchaseActionState.restored
            : PurchaseActionState.purchased;
        actionSequence = previousSequence + 1;
      }
      _clearPendingTracking();
    } else if (wasPendingForUser) {
      if (_isTerminalFailureStatus(status) || _isPendingExpired()) {
        _clearPendingTracking();
        actionState = PurchaseActionState.error;
        errorMessage = _isTerminalFailureStatus(status)
            ? status.status
            : 'pending_expired';
        actionSequence = previousSequence + 1;
      } else {
        actionState = PurchaseActionState.pending;
        pendingUserId = watchedUserId;
      }
    }

    return SubscriptionState(
      status: status,
      products: products,
      actionState: actionState,
      isSandbox: service.isSandbox,
      errorMessage: errorMessage,
      selectedProductId: products.isNotEmpty ? products.first.id : null,
      pendingUserId: pendingUserId,
      actionSequence: actionSequence,
    );
  }

  int _readHttpAuthEpoch() {
    try {
      return ref.read(httpApiServiceProvider).authEpoch;
    } catch (_) {
      return 0;
    }
  }

  /// Pausa síncronamente compras, restauraciones y configuración de tienda
  /// tras rotar credenciales HTTP hasta que `/me` confirme la nueva cuenta.
  void pauseForSessionRotation({int? expectedAuthEpoch}) {
    final epoch = expectedAuthEpoch ?? _readHttpAuthEpoch();
    ref.read(subscriptionSessionRotationLockProvider).pauseForEpoch(epoch);
    _clearPendingTracking();
    _lastConfiguredUserId = null;
  }

  bool get isPausedForSessionRotation => ref
      .read(subscriptionSessionRotationLockProvider)
      .isPausedFor(_readHttpAuthEpoch());

  String _readCurrentUserId() {
    try {
      return ref.read(meProvider).value?.id.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Permite al usuario descartar o cancelar explícitamente el estado pendiente.
  void dismissPending() {
    _clearPendingTracking();
    final current = state.value;
    if (current == null || current.actionState != PurchaseActionState.pending) {
      return;
    }
    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.idle,
        clearPendingUserId: true,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );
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
    final refreshSeq = ++_refreshSeq;
    final service = ref.read(subscriptionServiceProvider);
    if (service.isBlockedByBrand) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      _lastCompletedRefreshSeq = refreshSeq;
      state = const AsyncData(SubscriptionState.inactive(isSandbox: false));
      return;
    }

    final previous = state.value;
    final startHttpEpoch = _readHttpAuthEpoch();
    if (isPausedForSessionRotation) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      return;
    }
    final userId = _readCurrentUserId();

    if (_lastConfiguredUserId != null && _lastConfiguredUserId != userId) {
      _clearPendingTracking();
      service.invalidateForAccountSwitch();
    }

    if (userId.isEmpty) {
      _clearPendingTracking();
      final startEpoch = _pendingEpoch;
      _lastConfiguredUserId = null;
      await service.logOut();
      if (!ref.mounted) return;
      final products = await service.fetchProducts();
      if (!ref.mounted) return;
      if (_readCurrentUserId().isNotEmpty ||
          startEpoch != _pendingEpoch ||
          refreshSeq < _lastCompletedRefreshSeq) {
        return;
      }
      _lastCompletedRefreshSeq = refreshSeq;
      final latestBase = state.value ?? previous ?? const SubscriptionState();
      final selectedStillValid =
          latestBase.selectedProductId != null &&
          products.any((p) => p.id == latestBase.selectedProductId);
      final selectedId = selectedStillValid
          ? latestBase.selectedProductId
          : (products.isNotEmpty ? products.first.id : null);
      state = AsyncData(
        latestBase.copyWith(
          status: SubscriptionStatus.inactive,
          products: products,
          actionState: PurchaseActionState.idle,
          isSandbox: service.isSandbox,
          selectedProductId: selectedId,
          clearSelectedProductId: selectedId == null,
          clearPendingUserId: true,
          clearErrorMessage: true,
          restoreFoundNone: false,
        ),
      );
      return;
    }

    final wasPendingForUser =
        _isPendingActiveFor(userId) || (previous?.hasPendingFor(userId) ?? false);
    if (wasPendingForUser && _pendingUserId != userId) {
      _pendingUserId = userId;
      _pendingStartedAt ??= ref.read(subscriptionClockProvider)();
    }
    final startEpoch = _pendingEpoch;

    if (previous != null && !wasPendingForUser) {
      state = AsyncData(
        previous.copyWith(
          actionState: PurchaseActionState.loading,
          clearErrorMessage: true,
          restoreFoundNone: false,
        ),
      );
    }

    try {
      await service.configure(appUserId: userId);
      if (!ref.mounted) return;
      if (_readCurrentUserId() != userId ||
          isPausedForSessionRotation ||
          _readHttpAuthEpoch() != startHttpEpoch ||
          startEpoch != _pendingEpoch ||
          refreshSeq < _lastCompletedRefreshSeq) {
        return;
      }
      _lastConfiguredUserId = userId;

      final status = await service.fetchStatus();
      final products = await service.fetchProducts();
      if (!ref.mounted) return;

      // Descarta resultados rezagados si cambió la cuenta, avanzó la época
      // de estado pendiente (p.ej. dismissPending o confirmación activa) o un
      // refresco más reciente ya completó.
      if (_readCurrentUserId() != userId ||
          isPausedForSessionRotation ||
          _readHttpAuthEpoch() != startHttpEpoch ||
          startEpoch != _pendingEpoch ||
          refreshSeq < _lastCompletedRefreshSeq) {
        return;
      }

      final base = state.value ?? previous ?? const SubscriptionState();
      final selectedStillValid =
          base.selectedProductId != null &&
          products.any((p) => p.id == base.selectedProductId);
      final selectedId = selectedStillValid
          ? base.selectedProductId
          : (products.isNotEmpty ? products.first.id : null);

      PurchaseActionState nextActionState = PurchaseActionState.idle;
      String? nextPendingUserId;
      bool clearPending = true;
      String? nextError;
      bool clearError = true;
      var nextSequence = base.actionSequence;

      if (status.isEntitled) {
        if (wasPendingForUser) {
          final fromRestore = _pendingFromRestore;
          _clearPendingTracking();
          ref.invalidate(meProvider);
          ref.invalidate(tracksProvider);
          nextActionState = fromRestore
              ? PurchaseActionState.restored
              : PurchaseActionState.purchased;
          nextSequence = base.actionSequence + 1;
        } else {
          _clearPendingTracking();
        }
      } else if (wasPendingForUser) {
        if (_isTerminalFailureStatus(status) || _isPendingExpired()) {
          _clearPendingTracking();
          nextActionState = PurchaseActionState.error;
          nextError = _isTerminalFailureStatus(status)
              ? status.status
              : 'pending_expired';
          clearError = false;
          nextSequence = base.actionSequence + 1;
        } else {
          // Mantiene estado pendiente entre múltiples reanudaciones hasta
          // confirmación del webhook, fallo terminal/expiración o cancelación.
          nextActionState = PurchaseActionState.pending;
          nextPendingUserId = userId;
          clearPending = false;
        }
      }

      _lastCompletedRefreshSeq = refreshSeq;
      state = AsyncData(
        base.copyWith(
          status: status,
          products: products,
          actionState: nextActionState,
          isSandbox: service.isSandbox,
          selectedProductId: selectedId,
          clearSelectedProductId: selectedId == null,
          pendingUserId: nextPendingUserId,
          clearPendingUserId: clearPending,
          errorMessage: nextError,
          clearErrorMessage: clearError,
          restoreFoundNone: false,
          actionSequence: nextSequence,
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.w('SUBSCRIPTION', 'Error refreshing subscription state: $e');
      if (!ref.mounted) return;
      if (_readCurrentUserId() != userId ||
          startEpoch != _pendingEpoch ||
          refreshSeq < _lastCompletedRefreshSeq) {
        return;
      }
      _lastCompletedRefreshSeq = refreshSeq;
      final base = state.value ?? previous;
      if (wasPendingForUser && base != null) {
        state = AsyncData(
          base.copyWith(
            actionState: PurchaseActionState.pending,
            pendingUserId: userId,
            clearErrorMessage: true,
            restoreFoundNone: false,
          ),
        );
      } else if (base != null) {
        state = AsyncData(
          base.copyWith(
            actionState: PurchaseActionState.error,
            errorMessage: 'refresh_failed',
            actionSequence: base.actionSequence + 1,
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

    if (isPausedForSessionRotation) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'session_updating',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return const PurchaseOutcome.failed('session_updating');
    }

    // Exige una cuenta activa y autenticada antes de tocar la tienda.
    final activeUserId = _readCurrentUserId();
    if (activeUserId.isEmpty) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      await service.logOut();
      if (!ref.mounted) {
        return const PurchaseOutcome.failed('unauthenticated_user');
      }
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'unauthenticated_user',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return const PurchaseOutcome.failed('unauthenticated_user');
    }

    final startHttpEpoch = _readHttpAuthEpoch();
    _pendingEpoch++;
    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.purchasing,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );

    // Confirma identidad activa y verificada en tienda antes de comprar.
    await service.configure(appUserId: activeUserId);
    if (!ref.mounted) return PurchaseOutcome.cancelled;

    if (isPausedForSessionRotation || _readHttpAuthEpoch() != startHttpEpoch) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'session_updating',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return const PurchaseOutcome.failed('session_updating');
    }

    final purchaseClient = ref.read(subscriptionPurchaseClientProvider);
    if (_readCurrentUserId() != activeUserId ||
        !_isStoreIdentityVerified(purchaseClient, activeUserId)) {
      _clearPendingTracking();
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'store_identity_unverified',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return const PurchaseOutcome.failed('store_identity_unverified');
    }
    _lastConfiguredUserId = activeUserId;

    final outcome = await service.purchase(product);
    if (!ref.mounted) return outcome;
    if (_readCurrentUserId() != activeUserId ||
        isPausedForSessionRotation ||
        _readHttpAuthEpoch() != startHttpEpoch) {
      _clearPendingTracking();
      return PurchaseOutcome.cancelled;
    }

    final refreshedStatus = service.currentStatus;
    final nextSequence = current.actionSequence + 1;

    switch (outcome) {
      case PurchaseOutcomePurchased():
        // Si el webhook aún no confirma el acceso en el servidor, mostramos estado pendiente
        // ligado al usuario activo (sobrevive a la invalidación de meProvider).
        final effectiveAction = refreshedStatus.isEntitled
            ? PurchaseActionState.purchased
            : PurchaseActionState.pending;
        if (effectiveAction == PurchaseActionState.pending) {
          _setPendingTracking(activeUserId, fromRestore: false);
        } else {
          _clearPendingTracking();
        }
        state = AsyncData(
          current.copyWith(
            status: refreshedStatus,
            actionState: effectiveAction,
            pendingUserId: effectiveAction == PurchaseActionState.pending
                ? activeUserId
                : null,
            clearPendingUserId: effectiveAction != PurchaseActionState.pending,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
        ref.invalidate(meProvider);
        ref.invalidate(tracksProvider);
      case PurchaseOutcomeCancelled():
        _clearPendingTracking();
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.cancelled,
            clearPendingUserId: true,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
      case PurchaseOutcomePending():
        _setPendingTracking(activeUserId, fromRestore: false);
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.pending,
            pendingUserId: activeUserId,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
      case PurchaseOutcomeFailed(:final message):
        _clearPendingTracking();
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.error,
            errorMessage: message,
            clearPendingUserId: true,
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

    if (isPausedForSessionRotation) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'session_updating',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return false;
    }

    // Exige cuenta activa y autenticada antes de restaurar compras.
    final activeUserId = _readCurrentUserId();
    if (activeUserId.isEmpty) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      await service.logOut();
      if (!ref.mounted) return false;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'unauthenticated_user',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return false;
    }

    final startHttpEpoch = _readHttpAuthEpoch();
    _pendingEpoch++;
    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.restoring,
        clearErrorMessage: true,
        restoreFoundNone: false,
      ),
    );

    await service.configure(appUserId: activeUserId);
    if (!ref.mounted) return false;

    if (isPausedForSessionRotation || _readHttpAuthEpoch() != startHttpEpoch) {
      _clearPendingTracking();
      _lastConfiguredUserId = null;
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'session_updating',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return false;
    }

    final purchaseClient = ref.read(subscriptionPurchaseClientProvider);
    if (_readCurrentUserId() != activeUserId ||
        !_isStoreIdentityVerified(purchaseClient, activeUserId)) {
      _clearPendingTracking();
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'store_identity_unverified',
          clearPendingUserId: true,
          restoreFoundNone: false,
          actionSequence: current.actionSequence + 1,
        ),
      );
      return false;
    }
    _lastConfiguredUserId = activeUserId;

    final syncSignal = ref.read(_entitlementSyncSignalProvider);
    final syncCountBefore = syncSignal.count;

    try {
      final restored = await service.restore();
      if (!ref.mounted) return restored;
      if (_readCurrentUserId() != activeUserId ||
          isPausedForSessionRotation ||
          _readHttpAuthEpoch() != startHttpEpoch) {
        _clearPendingTracking();
        return false;
      }

      final refreshedStatus = service.currentStatus;
      final nextSequence = current.actionSequence + 1;
      final storeReportedActive =
          syncSignal.count > syncCountBefore ||
          (purchaseClient is RevenueCatPurchaseClient &&
              purchaseClient.lastRestoreFoundActiveEntitlement);

      if (restored || refreshedStatus.isEntitled) {
        _clearPendingTracking();
        state = AsyncData(
          current.copyWith(
            status: refreshedStatus,
            actionState: PurchaseActionState.restored,
            clearPendingUserId: true,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
        ref.invalidate(meProvider);
        ref.invalidate(tracksProvider);
        return true;
      }

      if (storeReportedActive) {
        // La tienda reportó derechos activos pero el webhook aún no actualiza el servidor.
        _setPendingTracking(activeUserId, fromRestore: true);
        state = AsyncData(
          current.copyWith(
            status: refreshedStatus,
            actionState: PurchaseActionState.pending,
            pendingUserId: activeUserId,
            clearErrorMessage: true,
            restoreFoundNone: false,
            actionSequence: nextSequence,
          ),
        );
        return false;
      }

      _clearPendingTracking();
      state = AsyncData(
        current.copyWith(
          status: refreshedStatus,
          actionState: PurchaseActionState.idle,
          clearPendingUserId: true,
          clearErrorMessage: true,
          restoreFoundNone: true,
          actionSequence: nextSequence,
        ),
      );
      return false;
    } catch (e) {
      AppLogger.w('SUBSCRIPTION', 'Restore purchases failed: $e');
      if (!ref.mounted) return false;
      _clearPendingTracking();
      state = AsyncData(
        current.copyWith(
          actionState: PurchaseActionState.error,
          errorMessage: 'restore_failed',
          clearPendingUserId: true,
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
