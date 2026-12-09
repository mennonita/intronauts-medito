import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/subscription/purchase_client.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/services/subscription/subscription_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class _MockHttpApiService extends Mock implements HttpApiService {}

class _FakePurchaseClient implements SubscriptionPurchaseClient {
  _FakePurchaseClient({
    required this.isSandbox,
    this.offerings = const [],
    this.purchaseResult = PurchaseOutcome.purchased,
    this.restoreResult = false,
    this.throwOnPurchase = false,
    this.throwOnRestore = false,
  });

  @override
  final bool isSandbox;

  List<SubscriptionProduct> offerings;
  PurchaseOutcome purchaseResult;
  bool restoreResult;
  bool throwOnPurchase;
  bool throwOnRestore;

  int configureCalls = 0;
  int fetchOfferingsCalls = 0;
  int purchaseCalls = 0;
  int restoreCalls = 0;
  int logOutCalls = 0;
  String? lastConfiguredUserId;
  SubscriptionProduct? lastPurchasedProduct;

  @override
  Future<void> configure({required String appUserId}) async {
    configureCalls++;
    lastConfiguredUserId = appUserId;
  }

  @override
  Future<List<SubscriptionProduct>> fetchOfferings() async {
    fetchOfferingsCalls++;
    return offerings;
  }

  @override
  Future<PurchaseOutcome> purchaseProduct(SubscriptionProduct product) async {
    purchaseCalls++;
    lastPurchasedProduct = product;
    if (throwOnPurchase) {
      throw StateError('Internal store stack trace should never leak');
    }
    return purchaseResult;
  }

  @override
  Future<bool> restorePurchases() async {
    restoreCalls++;
    if (throwOnRestore) {
      throw const SubscriptionStoreException('store_problem');
    }
    return restoreResult;
  }

  @override
  Future<void> logOut() async {
    logOutCalls++;
  }
}

const _monthlyProduct = SubscriptionProduct(
  id: 'plan_monthly',
  code: 'intronauts_monthly',
  title: 'Mensual',
  description: 'Acceso completo mensual',
  billingPeriod: 'monthly',
  storeProductId: 'app.intronauts.membership.monthly',
  displayPrice: '\$149 MXN / mes',
  currency: 'MXN',
);

void main() {
  late _MockHttpApiService mockHttp;

  setUp(() {
    mockHttp = _MockHttpApiService();
  });

  group('SubscriptionService - purchase & server truth', () {
    test(
      'purchase success refreshes server truth, updates entitlements, and notifies callback',
      () async {
        var entitlementsChangedCount = 0;
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          purchaseResult: PurchaseOutcome.purchased,
        );

        when(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).thenAnswer(
          (_) async => {
            'appUserId': 'user-123',
            'isEntitled': true,
            'activeEntitlements': ['member'],
            'activeProductId': 'app.intronauts.membership.monthly',
            'status': 'active',
            'willRenew': true,
            'provider': 'revenuecat',
          },
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
          onEntitlementsChanged: () => entitlementsChangedCount++,
        );

        final outcome = await service.purchase(_monthlyProduct);

        expect(outcome, PurchaseOutcome.purchased);
        expect(fakeStore.purchaseCalls, 1);
        expect(fakeStore.lastPurchasedProduct, _monthlyProduct);
        verify(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).called(1);
        expect(service.currentStatus.isEntitled, isTrue);
        expect(service.currentStatus.activeEntitlements, ['member']);
        expect(service.currentStatus.provider, 'revenuecat');
        expect(entitlementsChangedCount, 1);
      },
    );

    test(
      'non-sandbox purchase never grants client-only entitlement if server reports inactive',
      () async {
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          purchaseResult: PurchaseOutcome.purchased,
        );

        when(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).thenAnswer(
          (_) async => {
            'appUserId': 'user-123',
            'isEntitled': false,
            'activeEntitlements': <String>[],
            'status': 'inactive',
            'provider': 'none',
          },
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
        );

        final outcome = await service.purchase(_monthlyProduct);

        expect(outcome, PurchaseOutcome.purchased);
        verify(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).called(1);
        expect(service.currentStatus.isEntitled, isFalse);
      },
    );

    test(
      'sandbox purchase queries server truth first and falls back to sandbox entitlement',
      () async {
        final sandboxStore = SandboxPurchaseClient(brand: AppBrand.intronauts);

        when(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).thenAnswer(
          (_) async => {
            'isEntitled': false,
            'status': 'inactive',
          },
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: sandboxStore,
          brand: AppBrand.intronauts,
        );

        final outcome = await service.purchase(_monthlyProduct);

        expect(outcome, PurchaseOutcome.purchased);
        verify(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).called(1);
        expect(service.isSandbox, isTrue);
        expect(service.currentStatus.isEntitled, isTrue);
        expect(service.currentStatus.provider, 'sandbox');
      },
    );

    test(
      'user cancellation returns PurchaseOutcome.cancelled without error or server entitlement grant',
      () async {
        var entitlementsChangedCount = 0;
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          purchaseResult: PurchaseOutcome.cancelled,
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
          onEntitlementsChanged: () => entitlementsChangedCount++,
        );

        final outcome = await service.purchase(_monthlyProduct);

        expect(outcome, PurchaseOutcome.cancelled);
        expect(outcome.isCancelled, isTrue);
        expect(service.currentStatus.isEntitled, isFalse);
        expect(entitlementsChangedCount, 0);
        verifyNever(() => mockHttp.getRequest(any()));
      },
    );

    test('pending purchase returns PurchaseOutcome.pending cleanly', () async {
      final fakeStore = _FakePurchaseClient(
        isSandbox: false,
        purchaseResult: PurchaseOutcome.pending,
      );

      final service = SubscriptionService(
        httpClient: mockHttp,
        purchaseClient: fakeStore,
        brand: AppBrand.intronauts,
      );

      final outcome = await service.purchase(_monthlyProduct);

      expect(outcome, PurchaseOutcome.pending);
      expect(outcome.isPending, isTrue);
      expect(service.currentStatus.isEntitled, isFalse);
    });

    test(
      'store failure returns PurchaseOutcome.failed safely without leaking stack trace',
      () async {
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          throwOnPurchase: true,
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
        );

        final outcome = await service.purchase(_monthlyProduct);

        expect(outcome.isFailed, isTrue);
        expect(outcome.errorMessage, 'purchase_failed');
        expect(outcome.errorMessage, isNot(contains('stack trace')));
        expect(service.currentStatus.isEntitled, isFalse);
      },
    );
  });

  group('SubscriptionService - restore purchases', () {
    test(
      'restore with active entitlement refreshes server truth and unlocks entitlement',
      () async {
        var entitlementsChangedCount = 0;
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          restoreResult: true,
        );

        when(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).thenAnswer(
          (_) async => {
            'appUserId': 'user-456',
            'isEntitled': true,
            'activeEntitlements': ['member'],
            'activeProductId': 'app.intronauts.membership.annual',
            'status': 'active',
            'provider': 'revenuecat',
          },
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
          onEntitlementsChanged: () => entitlementsChangedCount++,
        );

        final restored = await service.restore();

        expect(restored, isTrue);
        expect(fakeStore.restoreCalls, 1);
        verify(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).called(1);
        expect(service.currentStatus.isEntitled, isTrue);
        expect(entitlementsChangedCount, 1);
      },
    );

    test(
      'restore with no purchases returns false cleanly and keeps status inactive',
      () async {
        var entitlementsChangedCount = 0;
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          restoreResult: false,
        );

        when(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).thenAnswer(
          (_) async => {
            'isEntitled': false,
            'activeEntitlements': <String>[],
            'status': 'inactive',
          },
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
          onEntitlementsChanged: () => entitlementsChangedCount++,
        );

        final restored = await service.restore();

        expect(restored, isFalse);
        expect(fakeStore.restoreCalls, 1);
        verify(
          () => mockHttp.getRequest(HTTPConstants.billingSubscription),
        ).called(1);
        expect(service.currentStatus.isEntitled, isFalse);
        expect(entitlementsChangedCount, 0);
      },
    );

    test(
      'restore propagates sanitized store exception when store fails',
      () async {
        final fakeStore = _FakePurchaseClient(
          isSandbox: false,
          throwOnRestore: true,
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.intronauts,
        );

        await expectLater(
          service.restore(),
          throwsA(isA<SubscriptionStoreException>()),
        );
        expect(service.currentStatus.isEntitled, isFalse);
      },
    );
  });

  group('SubscriptionService - products merging & error mapping', () {
    test('fetchProducts merges localized store prices onto backend catalog', () async {
      final fakeStore = _FakePurchaseClient(
        isSandbox: false,
        offerings: const [
          SubscriptionProduct(
            id: '\$rc_monthly',
            code: '\$rc_monthly',
            title: 'Store Monthly',
            description: 'From Apple',
            billingPeriod: 'monthly',
            storeProductId: 'app.intronauts.membership.monthly',
            displayPrice: '\$159.00 MXN',
            currency: 'MXN',
            isSandbox: false,
          ),
        ],
      );

      when(
        () => mockHttp.getRequest(HTTPConstants.billingProducts),
      ).thenAnswer(
        (_) async => {
          'products': [
            {
              'id': 'plan_monthly',
              'code': 'intronauts_monthly',
              'title': 'Membresía Mensual',
              'description': 'Acceso completo',
              'billingPeriod': 'monthly',
              'storeProductId': 'app.intronauts.membership.monthly',
              'displayPrice': '\$149 MXN',
              'currency': 'MXN',
            },
          ],
        },
      );

      final service = SubscriptionService(
        httpClient: mockHttp,
        purchaseClient: fakeStore,
        brand: AppBrand.intronauts,
      );

      final products = await service.fetchProducts();

      expect(products, hasLength(1));
      expect(products.first.id, 'plan_monthly');
      expect(products.first.title, 'Membresía Mensual');
      expect(products.first.displayPrice, '\$159.00 MXN');
      expect(products.first.isSandbox, isFalse);
    });

    test('mapPurchasesErrorCodeToOutcome maps RevenueCat codes cleanly', () {
      expect(
        mapPurchasesErrorCodeToOutcome(
          PurchasesErrorCode.purchaseCancelledError,
        ),
        PurchaseOutcome.cancelled,
      );
      expect(
        mapPurchasesErrorCodeToOutcome(PurchasesErrorCode.paymentPendingError),
        PurchaseOutcome.pending,
      );
      expect(
        mapPurchasesErrorCodeToOutcome(PurchasesErrorCode.storeProblemError),
        const PurchaseOutcome.failed('store_problem'),
      );
      expect(
        mapPurchasesErrorCodeToOutcome(PurchasesErrorCode.networkError),
        const PurchaseOutcome.failed('network_error'),
      );
    });
  });

  group('Casa Tíbet compliance boundary (zero-paywall guard)', () {
    test(
      'blocks fetchProducts, fetchStatus, purchase, restore, and configure completely',
      () async {
        final fakeStore = _FakePurchaseClient(
          isSandbox: true,
          offerings: SandboxPurchaseClient.defaultSandboxProducts,
          purchaseResult: PurchaseOutcome.purchased,
          restoreResult: true,
        );

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: fakeStore,
          brand: AppBrand.casaTibet,
        );

        expect(service.isBlockedByBrand, isTrue);
        expect(service.isSandbox, isFalse);

        await service.configure(appUserId: 'ct-user-1');
        final products = await service.fetchProducts();
        final status = await service.fetchStatus();
        final purchaseOutcome = await service.purchase(_monthlyProduct);
        final restoreResult = await service.restore();

        expect(products, isEmpty);
        expect(status, SubscriptionStatus.inactive);
        expect(purchaseOutcome, PurchaseOutcome.cancelled);
        expect(restoreResult, isFalse);

        expect(fakeStore.configureCalls, 0);
        expect(fakeStore.fetchOfferingsCalls, 0);
        expect(fakeStore.purchaseCalls, 0);
        expect(fakeStore.restoreCalls, 0);
        verifyNever(() => mockHttp.getRequest(any()));
      },
    );

    test(
      'canShowPaywall is ALWAYS false for Casa Tíbet even when features.subscriptions and sandbox are true',
      () {
        const enabledFeatures = CommunityFeatures(subscriptions: true);
        const disabledFeatures = CommunityFeatures(subscriptions: false);

        expect(
          canShowPaywall(
            brand: AppBrand.casaTibet,
            features: enabledFeatures,
            isSandbox: true,
          ),
          isFalse,
        );
        expect(
          canShowPaywall(
            brand: AppBrand.casaTibet,
            features: enabledFeatures,
            isSandbox: false,
          ),
          isFalse,
        );

        // Intronauts: enabled by feature flag OR local sandbox mode.
        expect(
          canShowPaywall(
            brand: AppBrand.intronauts,
            features: enabledFeatures,
            isSandbox: false,
          ),
          isTrue,
        );
        expect(
          canShowPaywall(
            brand: AppBrand.intronauts,
            features: disabledFeatures,
            isSandbox: true,
          ),
          isTrue,
        );
        expect(
          canShowPaywall(
            brand: AppBrand.intronauts,
            features: disabledFeatures,
            isSandbox: false,
          ),
          isFalse,
        );
      },
    );

    test(
      'hasRevenueCatCredentials is always false for Casa Tíbet even with keys',
      () {
        expect(
          hasRevenueCatCredentials(
            brand: AppBrand.casaTibet,
            iosApiKey: 'appl_test_key',
            androidApiKey: 'goog_test_key',
            platform: TargetPlatform.iOS,
            isWeb: false,
          ),
          isFalse,
        );
        expect(
          hasRevenueCatCredentials(
            brand: AppBrand.intronauts,
            iosApiKey: 'appl_test_key',
            androidApiKey: '',
            platform: TargetPlatform.iOS,
            isWeb: false,
          ),
          isTrue,
        );
        expect(
          hasRevenueCatCredentials(
            brand: AppBrand.intronauts,
            iosApiKey: 'appl_test_key',
            androidApiKey: '',
            platform: TargetPlatform.android,
            isWeb: false,
          ),
          isFalse,
        );
      },
    );
  });

  group('PAY-02: RevenueCatPurchaseClient identity verification & account switching', () {
    test(
      'clears verified identity and logs out RevenueCat when appUserId becomes empty or logOut is called',
      () async {
        final loggedInUsers = <String>[];
        var logOutCalls = 0;
        var restoreCalls = 0;
        var isConfigured = false;

        final client = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async {
            isConfigured = true;
          },
          logInSdk: (userId) async {
            loggedInUsers.add(userId);
          },
          logOutSdk: () async {
            logOutCalls++;
          },
          restoreHasActiveEntitlementsSdk: () async {
            restoreCalls++;
            return true;
          },
        );

        // Before configure, identity is unverified: purchase & restore must fail safely.
        expect(client.isIdentityVerified, isFalse);
        expect(
          await client.purchaseProduct(_monthlyProduct),
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        await expectLater(
          client.restorePurchases(),
          throwsA(
            isA<SubscriptionStoreException>().having(
              (e) => e.code,
              'code',
              'store_identity_unverified',
            ),
          ),
        );
        expect(restoreCalls, 0);

        // Authenticate user-a.
        await client.configure(appUserId: 'user-a');
        expect(client.isIdentityVerified, isTrue);
        expect(client.isIdentityVerifiedFor('user-a'), isTrue);
        expect(client.verifiedUserId, 'user-a');
        expect(loggedInUsers, ['user-a']);

        // Configure with empty userId clears verified identity and logs out RevenueCat.
        await client.configure(appUserId: '   ');
        expect(client.isIdentityVerified, isFalse);
        expect(client.isIdentityVerifiedFor('user-a'), isFalse);
        expect(client.verifiedUserId, isNull);
        expect(logOutCalls, 1);

        // Purchase & restore must fail safely once identity is cleared.
        expect(
          await client.purchaseProduct(_monthlyProduct),
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        await expectLater(
          client.restorePurchases(),
          throwsA(
            isA<SubscriptionStoreException>().having(
              (e) => e.code,
              'code',
              'store_identity_unverified',
            ),
          ),
        );

        // Re-verify user-a then call logOut() directly -> must also clear _identityVerified.
        await client.configure(appUserId: 'user-a');
        expect(client.isIdentityVerifiedFor('user-a'), isTrue);
        await client.logOut();
        expect(client.isIdentityVerified, isFalse);
        expect(client.verifiedUserId, isNull);
        expect(logOutCalls, 2);
        expect(
          await client.purchaseProduct(_monthlyProduct),
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
      },
    );

    test(
      'failed account switch clears previous account verified identity and prevents cross-account purchase/restore',
      () async {
        var isConfigured = false;
        var failUserB = true;

        final client = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async {
            isConfigured = true;
          },
          logInSdk: (userId) async {
            if (userId == 'user-b' && failUserB) {
              throw StateError('network down during logIn');
            }
          },
          logOutSdk: () async {},
          restoreHasActiveEntitlementsSdk: () async => true,
        );

        await client.configure(appUserId: 'user-a');
        expect(client.isIdentityVerifiedFor('user-a'), isTrue);

        // Switch to user-b fails: must NOT retain user-a's verified identity.
        await client.configure(appUserId: 'user-b');
        expect(client.isIdentityVerified, isFalse);
        expect(client.isIdentityVerifiedFor('user-a'), isFalse);
        expect(client.isIdentityVerifiedFor('user-b'), isFalse);
        expect(
          await client.purchaseProduct(_monthlyProduct),
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        await expectLater(
          client.restorePurchases(),
          throwsA(
            isA<SubscriptionStoreException>().having(
              (e) => e.code,
              'code',
              'store_identity_unverified',
            ),
          ),
        );

        // Once user-b logIn succeeds, identity is verified for user-b only.
        failUserB = false;
        await client.configure(appUserId: 'user-b');
        expect(client.isIdentityVerifiedFor('user-b'), isTrue);
        expect(client.isIdentityVerifiedFor('user-a'), isFalse);
        expect(await client.restorePurchases(), isTrue);
        expect(client.lastRestoreFoundActiveEntitlement, isTrue);
      },
    );

    test(
      'aborts purchase cleanly without calling purchaseSdk if logOut happens while getOfferings is in flight',
      () async {
        var isConfigured = false;
        var purchaseSdkCalls = 0;
        final offeringsStarted = Completer<void>();
        final offeringsCompleter = Completer<Offerings>();

        const storeProduct = StoreProduct(
          'app.intronauts.membership.monthly',
          'Acceso completo mensual',
          'Mensual',
          149.0,
          '\$149 MXN',
          'MXN',
        );
        const monthlyPackage = Package(
          '\$rc_monthly',
          PackageType.monthly,
          storeProduct,
          PresentedOfferingContext('default', null, null),
        );
        const offering = Offering(
          'default',
          'Default offering',
          <String, Object>{},
          <Package>[monthlyPackage],
          monthly: monthlyPackage,
        );
        const offerings = Offerings(
          <String, Offering>{'default': offering},
          current: offering,
        );

        final client = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async => isConfigured = true,
          logInSdk: (_) async {},
          logOutSdk: () async {},
          getOfferingsSdk: () {
            if (!offeringsStarted.isCompleted) offeringsStarted.complete();
            return offeringsCompleter.future;
          },
          purchaseSdk: (_) async {
            purchaseSdkCalls++;
          },
        );

        await client.configure(appUserId: 'user-a');
        expect(client.isIdentityVerifiedFor('user-a'), isTrue);

        // Start purchase for user-a; getOfferingsSdk suspends.
        final purchaseFuture = client.purchaseProduct(_monthlyProduct);
        await offeringsStarted.future;

        // Logout runs while getOfferingsSdk is still in flight.
        await client.logOut();
        expect(client.isIdentityVerified, isFalse);

        // Now getOfferingsSdk returns offerings -> purchase must abort cleanly!
        offeringsCompleter.complete(offerings);
        final outcome = await purchaseFuture;

        expect(
          outcome,
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        expect(purchaseSdkCalls, 0);
      },
    );

    test(
      'aborts purchase cleanly without calling purchaseSdk if account switches to user-b while getOfferings is in flight',
      () async {
        var isConfigured = false;
        var purchaseSdkCalls = 0;
        final offeringsStarted = Completer<void>();
        final offeringsCompleter = Completer<Offerings>();

        const storeProduct = StoreProduct(
          'app.intronauts.membership.monthly',
          'Acceso completo mensual',
          'Mensual',
          149.0,
          '\$149 MXN',
          'MXN',
        );
        const monthlyPackage = Package(
          '\$rc_monthly',
          PackageType.monthly,
          storeProduct,
          PresentedOfferingContext('default', null, null),
        );
        const offering = Offering(
          'default',
          'Default offering',
          <String, Object>{},
          <Package>[monthlyPackage],
          monthly: monthlyPackage,
        );
        const offerings = Offerings(
          <String, Offering>{'default': offering},
          current: offering,
        );

        final client = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async => isConfigured = true,
          logInSdk: (_) async {},
          logOutSdk: () async {},
          getOfferingsSdk: () {
            if (!offeringsStarted.isCompleted) offeringsStarted.complete();
            return offeringsCompleter.future;
          },
          purchaseSdk: (_) async {
            purchaseSdkCalls++;
          },
        );

        await client.configure(appUserId: 'user-a');
        final purchaseFuture = client.purchaseProduct(_monthlyProduct);
        await offeringsStarted.future;

        // Account switches to user-b while user-a's getOfferings is in flight.
        await client.configure(appUserId: 'user-b');
        expect(client.isIdentityVerifiedFor('user-b'), isTrue);

        // Stale offerings resolve -> must NOT attribute purchase to user-b!
        offeringsCompleter.complete(offerings);
        final outcome = await purchaseFuture;

        expect(
          outcome,
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        expect(purchaseSdkCalls, 0);
        expect(client.isIdentityVerifiedFor('user-b'), isTrue);
      },
    );

    test(
      'PAY-02: aborts purchase cleanly without calling purchaseSdk if httpSessionEpochProvider advances while getOfferings is in flight',
      () async {
        var isConfigured = false;
        var purchaseSdkCalls = 0;
        var httpEpoch = 1;
        final offeringsStarted = Completer<void>();
        final offeringsCompleter = Completer<Offerings>();

        const storeProduct = StoreProduct(
          'app.intronauts.membership.monthly',
          'Acceso completo mensual',
          'Mensual',
          149.0,
          '\$149 MXN',
          'MXN',
        );
        const monthlyPackage = Package(
          '\$rc_monthly',
          PackageType.monthly,
          storeProduct,
          PresentedOfferingContext('default', null, null),
        );
        const offering = Offering(
          'default',
          'Default offering',
          <String, Object>{},
          <Package>[monthlyPackage],
          monthly: monthlyPackage,
        );
        const offerings = Offerings(
          <String, Offering>{'default': offering},
          current: offering,
        );

        final client = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          httpSessionEpochProvider: () => httpEpoch,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async => isConfigured = true,
          logInSdk: (_) async {},
          logOutSdk: () async {},
          getOfferingsSdk: () {
            if (!offeringsStarted.isCompleted) offeringsStarted.complete();
            return offeringsCompleter.future;
          },
          purchaseSdk: (_) async {
            purchaseSdkCalls++;
          },
        );

        await client.configure(appUserId: 'user-a');
        expect(client.isIdentityVerifiedFor('user-a'), isTrue);

        final purchaseFuture = client.purchaseProduct(_monthlyProduct);
        await offeringsStarted.future;

        // HTTP session rotates (e.g. recovery) while getOfferings is still in flight.
        httpEpoch = 2;
        expect(client.isIdentityVerified, isFalse);

        offeringsCompleter.complete(offerings);
        final outcome = await purchaseFuture;

        expect(
          outcome,
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        expect(purchaseSdkCalls, 0);
      },
    );
  });

  group('PAY-03: SubscriptionService.fetchStatus ordering and account isolation', () {
    test(
      'out-of-order fetchStatus responses never overwrite SubscriptionService.lastStatus with stale inactive status',
      () async {
        final mockHttp = _MockHttpApiService();
        final slowCompleter = Completer<Map<String, dynamic>>();
        final fastCompleter = Completer<Map<String, dynamic>>();
        var calls = 0;

        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) {
          calls++;
          return calls == 1 ? slowCompleter.future : fastCompleter.future;
        });

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: _FakePurchaseClient(isSandbox: false),
          brand: AppBrand.intronauts,
        );
        await service.configure(appUserId: 'user-a');

        final slowFetch = service.fetchStatus();
        final fastFetch = service.fetchStatus();

        // Newer fetch #2 finishes first with active entitlement.
        fastCompleter.complete({
          'appUserId': 'user-a',
          'isEntitled': true,
          'activeEntitlements': ['member'],
          'status': 'active',
          'provider': 'revenuecat',
        });
        final fastStatus = await fastFetch;
        expect(fastStatus.isEntitled, isTrue);
        expect(service.lastStatus.isEntitled, isTrue);
        expect(service.currentStatus.isEntitled, isTrue);

        // Older fetch #1 resolves late with stale inactive status -> must NOT overwrite lastStatus!
        slowCompleter.complete({
          'appUserId': 'user-a',
          'isEntitled': false,
          'status': 'inactive',
        });
        final slowResult = await slowFetch;
        expect(slowResult.isEntitled, isTrue);
        expect(service.lastStatus.isEntitled, isTrue);
        expect(service.currentStatus.isEntitled, isTrue);
      },
    );

    test(
      'in-flight fetchStatus from previous account never overwrites lastStatus after logOut or account switch',
      () async {
        final mockHttp = _MockHttpApiService();
        final accountACompleter = Completer<Map<String, dynamic>>();

        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) => accountACompleter.future);

        final service = SubscriptionService(
          httpClient: mockHttp,
          purchaseClient: _FakePurchaseClient(isSandbox: false),
          brand: AppBrand.intronauts,
        );
        await service.configure(appUserId: 'user-a');

        final staleFetch = service.fetchStatus();
        await service.logOut();

        // Stale account-a response resolves with active entitlement after logout -> must be ignored!
        accountACompleter.complete({
          'appUserId': 'user-a',
          'isEntitled': true,
          'activeEntitlements': ['member'],
          'status': 'active',
          'provider': 'revenuecat',
        });
        final result = await staleFetch;
        expect(result.isEntitled, isFalse);
        expect(service.lastStatus.isEntitled, isFalse);
        expect(service.currentStatus.isEntitled, isFalse);
      },
    );
  });
}
