import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/subscription/purchase_client.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/views/subscription/paywall_screen.dart';
import 'package:mocktail/mocktail.dart';

const _testProducts = <SubscriptionProduct>[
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
    description: 'Acceso completo todo el año',
    billingPeriod: 'annual',
    storeProductId: 'app.intronauts.membership.annual',
    displayPrice: '\$1,199 MXN / año',
    currency: 'MXN',
    isSandbox: true,
  ),
];

class _StubSubscriptionNotifier extends SubscriptionNotifier {
  _StubSubscriptionNotifier({
    required this.initialState,
    this.nextPurchaseOutcome = PurchaseOutcome.purchased,
    this.nextRestoreResult = false,
  });

  final SubscriptionState initialState;
  PurchaseOutcome nextPurchaseOutcome;
  bool nextRestoreResult;

  int purchaseCalls = 0;
  int restoreCalls = 0;
  String? lastPurchasedProductId;

  @override
  Future<SubscriptionState> build() async => initialState;

  @override
  Future<PurchaseOutcome> purchaseSelected() async {
    purchaseCalls++;
    final current = state.value!;
    lastPurchasedProductId = current.selectedProduct?.id;
    final nextSeq = current.actionSequence + 1;

    switch (nextPurchaseOutcome) {
      case PurchaseOutcomePurchased():
        state = AsyncData(
          current.copyWith(
            status: SubscriptionStatus(
              appUserId: 'user-1',
              isEntitled: true,
              activeEntitlements: const ['member'],
              activeProductId: current.selectedProduct?.storeProductId,
              status: 'active',
              willRenew: true,
              provider: 'sandbox',
            ),
            actionState: PurchaseActionState.purchased,
            restoreFoundNone: false,
            actionSequence: nextSeq,
          ),
        );
      case PurchaseOutcomeCancelled():
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.cancelled,
            restoreFoundNone: false,
            actionSequence: nextSeq,
          ),
        );
      case PurchaseOutcomePending():
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.pending,
            restoreFoundNone: false,
            actionSequence: nextSeq,
          ),
        );
      case PurchaseOutcomeFailed(:final message):
        state = AsyncData(
          current.copyWith(
            actionState: PurchaseActionState.error,
            errorMessage: message,
            restoreFoundNone: false,
            actionSequence: nextSeq,
          ),
        );
    }

    return nextPurchaseOutcome;
  }

  @override
  Future<bool> restorePurchases() async {
    restoreCalls++;
    final current = state.value!;
    final nextSeq = current.actionSequence + 1;

    if (nextRestoreResult) {
      state = AsyncData(
        current.copyWith(
          status: const SubscriptionStatus(
            appUserId: 'user-1',
            isEntitled: true,
            activeEntitlements: ['member'],
            activeProductId: 'app.intronauts.membership.annual',
            status: 'active',
            willRenew: true,
            provider: 'revenuecat',
          ),
          actionState: PurchaseActionState.restored,
          restoreFoundNone: false,
          actionSequence: nextSeq,
        ),
      );
      return true;
    }

    state = AsyncData(
      current.copyWith(
        actionState: PurchaseActionState.idle,
        restoreFoundNone: true,
        actionSequence: nextSeq,
      ),
    );
    return false;
  }
}

Widget _buildTestApp({
  required _StubSubscriptionNotifier notifier,
  AppBrand? brandOverride,
}) {
  return ProviderScope(
    overrides: [
      subscriptionProvider.overrideWith(() => notifier),
      publicPoliciesFetcherProvider.overrideWithValue(
        (_) async => const PublicPoliciesPayload(
          terms: PublicPolicyDocument(
            kind: 'terms',
            title: 'Términos Intronauts',
            body: 'Condiciones de membresía.',
          ),
        ),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: PaywallScreen(brandOverride: brandOverride),
    ),
  );
}

void main() {
  testWidgets(
    'renders Intronauts paywall with plans, benefits, CTA, Restore button, and opens PolicyViewerScreen',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus.inactive,
          products: _testProducts,
          isSandbox: true,
          selectedProductId: 'sandbox_monthly',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.intronauts,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Membresía Intronauts'), findsOneWidget);
      expect(find.byKey(const ValueKey('paywall_sandbox_banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('paywall_benefit_modular')), findsOneWidget);
      expect(find.byKey(const ValueKey('paywall_benefit_journeys')), findsOneWidget);
      expect(find.byKey(const ValueKey('paywall_benefit_sync')), findsOneWidget);

      await tester.scrollUntilVisible(find.text('\$149 MXN / mes'), 200);
      expect(find.text('\$149 MXN / mes'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('\$1,199 MXN / año'), 200);
      expect(find.text('\$1,199 MXN / año'), findsOneWidget);

      final subscribeBtn = find.byKey(const ValueKey('paywall_subscribe_button'));
      await tester.scrollUntilVisible(subscribeBtn, 200);
      expect(subscribeBtn, findsOneWidget);

      final restoreBtn = find.byKey(const ValueKey('paywall_restore_button'));
      await tester.scrollUntilVisible(restoreBtn, 200);
      expect(restoreBtn, findsOneWidget);

      final legalNote = find.byKey(const ValueKey('paywall_legal_note'));
      await tester.scrollUntilVisible(legalNote, 200);
      expect(legalNote, findsOneWidget);

      // Scroll to Terms & Privacy link and verify navigation to PolicyViewerScreen.
      final termsLink = find.byKey(const ValueKey('paywall_terms_link'));
      await tester.scrollUntilVisible(termsLink, 200);
      await tester.tap(termsLink);
      await tester.pumpAndSettle();

      expect(find.byType(PolicyViewerScreen), findsOneWidget);
      expect(find.text('Términos Intronauts'), findsOneWidget);
    },
  );

  testWidgets(
    'selecting annual plan and tapping subscribe purchases selected plan and shows success feedback',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus.inactive,
          products: _testProducts,
          isSandbox: true,
          selectedProductId: 'sandbox_monthly',
        ),
        nextPurchaseOutcome: PurchaseOutcome.purchased,
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.intronauts,
        ),
      );
      await tester.pumpAndSettle();

      final annualCard = find.byKey(const ValueKey('paywall_plan_sandbox_annual'));
      await tester.scrollUntilVisible(annualCard, 200);
      await tester.tap(annualCard);
      await tester.pumpAndSettle();

      final subscribeBtn = find.byKey(const ValueKey('paywall_subscribe_button'));
      await tester.scrollUntilVisible(subscribeBtn, 200);
      await tester.tap(subscribeBtn);
      await tester.pumpAndSettle();

      expect(notifier.purchaseCalls, 1);
      expect(notifier.lastPurchasedProductId, 'sandbox_annual');
      expect(
        find.text('Membresía activada. Actualizando acceso...'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('paywall_active_card')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('paywall_subscribe_button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'displays cancelled, pending, and error SnackBar feedback gracefully',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus.inactive,
          products: _testProducts,
          isSandbox: false,
          selectedProductId: 'sandbox_monthly',
        ),
        nextPurchaseOutcome: PurchaseOutcome.cancelled,
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.intronauts,
        ),
      );
      await tester.pumpAndSettle();

      final subscribeBtn = find.byKey(const ValueKey('paywall_subscribe_button'));
      await tester.scrollUntilVisible(subscribeBtn, 200);

      await tester.tap(subscribeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Compra cancelada.'), findsOneWidget);

      notifier.nextPurchaseOutcome = PurchaseOutcome.pending;
      await tester.tap(subscribeBtn);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Tu compra está en proceso. Se activará en cuanto la tienda la confirme.',
        ),
        findsOneWidget,
      );

      notifier.nextPurchaseOutcome = const PurchaseOutcome.failed('store_problem');
      await tester.tap(subscribeBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('No pudimos completar la compra. Inténtalo de nuevo.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tapping Restore Purchases invokes controller and displays feedback for none and success',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus.inactive,
          products: _testProducts,
          isSandbox: false,
          selectedProductId: 'sandbox_monthly',
        ),
        nextRestoreResult: false,
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.intronauts,
        ),
      );
      await tester.pumpAndSettle();

      final restoreBtn = find.byKey(const ValueKey('paywall_restore_button'));
      await tester.scrollUntilVisible(restoreBtn, 200);
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();

      expect(notifier.restoreCalls, 1);
      expect(
        find.text('No encontramos compras activas para restaurar.'),
        findsOneWidget,
      );

      // Now simulate an active subscription found on restore.
      notifier.nextRestoreResult = true;
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();

      expect(notifier.restoreCalls, 2);
      expect(
        find.text('Membresía restaurada correctamente.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('paywall_active_card')), findsOneWidget);
    },
  );

  testWidgets(
    'renders active membership card and zero subscribe CTA when already entitled',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus(
            appUserId: 'member-1',
            isEntitled: true,
            activeEntitlements: ['member'],
            activeProductId: 'app.intronauts.membership.annual',
            status: 'active',
            willRenew: true,
            provider: 'revenuecat',
          ),
          products: _testProducts,
          isSandbox: false,
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.intronauts,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('paywall_active_card')), findsOneWidget);
      expect(find.text('Tu membresía está activa'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('paywall_subscribe_button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Casa Tíbet compliance guard renders ZERO prices and ZERO purchase buttons',
    (tester) async {
      final notifier = _StubSubscriptionNotifier(
        initialState: const SubscriptionState(
          status: SubscriptionStatus.inactive,
          products: _testProducts,
          isSandbox: true,
          selectedProductId: 'sandbox_monthly',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          notifier: notifier,
          brandOverride: AppBrand.casaTibet,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('paywall_brand_blocked')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('paywall_screen')), findsNothing);
      expect(
        find.byKey(const ValueKey('paywall_subscribe_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('paywall_restore_button')),
        findsNothing,
      );
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(Text), findsNothing);
      expect(find.textContaining('\$'), findsNothing);
      expect(find.textContaining('MXN'), findsNothing);
    },
  );

  group('PAY-02 & PAY-03: Real SubscriptionNotifier lifecycle & identity guards', () {
    testWidgets(
      'keeps PurchaseActionState.pending across multiple app resumes until delayed server webhook confirms',
      (tester) async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts.map((p) => p.copyWith(isSandbox: false)).toList(),
          purchaseResult: PurchaseOutcome.purchased,
        );

        var statusCalls = 0;
        var serverEntitled = false;
        when(() => mockHttp.getRequest(HTTPConstants.billingProducts)).thenAnswer(
          (_) async => {'products': <Object>[]},
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) async {
          statusCalls++;
          return serverEntitled
              ? {
                  'appUserId': 'user-delayed-1',
                  'isEntitled': true,
                  'activeEntitlements': ['member'],
                  'activeProductId': 'app.intronauts.membership.monthly',
                  'status': 'active',
                  'willRenew': true,
                  'provider': 'revenuecat',
                }
              : {
                  'appUserId': 'user-delayed-1',
                  'isEntitled': false,
                  'activeEntitlements': <String>[],
                  'status': 'inactive',
                  'provider': 'none',
                };
        });

        final container = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith(
              (_) async => const MeModel(id: 'user-delayed-1'),
            ),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PaywallScreen(brandOverride: AppBrand.intronauts),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final subscribeBtn = find.byKey(const ValueKey('paywall_subscribe_button'));
        await tester.scrollUntilVisible(subscribeBtn, 200);
        await tester.tap(subscribeBtn);
        await tester.pumpAndSettle();

        // Store succeeded, server still inactive -> pending scoped to user-delayed-1.
        var state = container.read(subscriptionProvider).value!;
        expect(state.actionState, PurchaseActionState.pending);
        expect(state.pendingUserId, 'user-delayed-1');
        expect(state.status.isEntitled, isFalse);

        // Resume #1: server STILL inactive -> MUST stay pending (not reset to idle).
        final callsBeforeResume1 = statusCalls;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(statusCalls, greaterThan(callsBeforeResume1));
        state = container.read(subscriptionProvider).value!;
        expect(state.actionState, PurchaseActionState.pending);
        expect(state.pendingUserId, 'user-delayed-1');
        expect(find.byKey(const ValueKey('paywall_active_card')), findsNothing);

        // Resume #2: server STILL inactive -> MUST still poll and stay pending.
        final callsBeforeResume2 = statusCalls;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(statusCalls, greaterThan(callsBeforeResume2));
        state = container.read(subscriptionProvider).value!;
        expect(state.actionState, PurchaseActionState.pending);
        expect(state.pendingUserId, 'user-delayed-1');

        // Resume #3: webhook finally lands -> transitions to active membership!
        serverEntitled = true;
        final callsBeforeResume3 = statusCalls;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(statusCalls, greaterThan(callsBeforeResume3));
        state = container.read(subscriptionProvider).value!;
        expect(state.status.isEntitled, isTrue);
        expect(state.pendingUserId, isNull);
        expect(find.byKey(const ValueKey('paywall_active_card')), findsOneWidget);
      },
    );

    testWidgets(
      'restore keeps pending state when store reports active entitlement before server webhook confirms',
      (tester) async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts.map((p) => p.copyWith(isSandbox: false)).toList(),
          restoreResult: true,
        );

        var serverEntitled = false;
        when(() => mockHttp.getRequest(HTTPConstants.billingProducts)).thenAnswer(
          (_) async => {'products': <Object>[]},
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) async {
          return serverEntitled
              ? {
                  'appUserId': 'user-restore-1',
                  'isEntitled': true,
                  'activeEntitlements': ['member'],
                  'status': 'active',
                  'provider': 'revenuecat',
                }
              : {
                  'appUserId': 'user-restore-1',
                  'isEntitled': false,
                  'activeEntitlements': <String>[],
                  'status': 'inactive',
                  'provider': 'none',
                };
        });

        final container = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith(
              (_) async => const MeModel(id: 'user-restore-1'),
            ),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PaywallScreen(brandOverride: AppBrand.intronauts),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final restoreBtn = find.byKey(const ValueKey('paywall_restore_button'));
        await tester.scrollUntilVisible(restoreBtn, 200);
        await tester.tap(restoreBtn);
        await tester.pumpAndSettle();

        // Store reported active entitlement, server hasn't caught up:
        // must show pending and MUST NOT report "no purchases found".
        var state = container.read(subscriptionProvider).value!;
        expect(state.actionState, PurchaseActionState.pending);
        expect(state.pendingUserId, 'user-restore-1');
        expect(state.restoreFoundNone, isFalse);
        expect(
          find.text('No encontramos compras activas para restaurar.'),
          findsNothing,
        );

        // Resume #1: server still inactive -> stays pending.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        state = container.read(subscriptionProvider).value!;
        expect(state.actionState, PurchaseActionState.pending);

        // Resume #2: server confirms -> restored & active card shown!
        serverEntitled = true;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        state = container.read(subscriptionProvider).value!;
        expect(state.status.isEntitled, isTrue);
        expect(state.pendingUserId, isNull);
        expect(find.byKey(const ValueKey('paywall_active_card')), findsOneWidget);
      },
    );

    test(
      'blocks purchase and restore safely when userId is empty or store identity is unverified',
      () async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts.map((p) => p.copyWith(isSandbox: false)).toList(),
          purchaseResult: PurchaseOutcome.purchased,
          restoreResult: true,
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingProducts)).thenAnswer(
          (_) async => {'products': <Object>[]},
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer(
          (_) async => {'isEntitled': false, 'status': 'inactive'},
        );

        final unauthContainer = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith((_) async => const MeModel(id: '')),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(unauthContainer.dispose);
        unauthContainer.listen(subscriptionProvider, (_, _) {});
        await unauthContainer.read(meProvider.future);

        await unauthContainer.read(subscriptionProvider.future);
        expect(store.logOutCalls, 1);

        final purchaseOutcome = await unauthContainer
            .read(subscriptionProvider.notifier)
            .purchaseSelected();
        expect(
          purchaseOutcome,
          const PurchaseOutcome.failed('unauthenticated_user'),
        );
        expect(
          unauthContainer.read(subscriptionProvider).value?.errorMessage,
          'unauthenticated_user',
        );
        expect(store.purchaseCalls, 0);

        final restoreOk = await unauthContainer
            .read(subscriptionProvider.notifier)
            .restorePurchases();
        expect(restoreOk, isFalse);
        expect(
          unauthContainer.read(subscriptionProvider).value?.errorMessage,
          'unauthenticated_user',
        );
        expect(store.restoreCalls, 0);

        // Now test with a non-empty userId whose RevenueCat logIn fails (unverified identity).
        var isConfigured = false;
        final rcClient = RevenueCatPurchaseClient(
          brand: AppBrand.intronauts,
          iosApiKey: 'appl_test_key',
          platform: TargetPlatform.iOS,
          isWeb: false,
          isConfiguredCheck: () async => isConfigured,
          configureSdk: (_) async => isConfigured = true,
          logInSdk: (_) async => throw StateError('logIn rejected'),
          logOutSdk: () async {},
          restoreHasActiveEntitlementsSdk: () async => true,
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingProducts)).thenAnswer(
          (_) async => {
            'products': [_testProducts.first.toJson()],
          },
        );

        final unverifiedContainer = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith(
              (_) async => const MeModel(id: 'user-unverified'),
            ),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(rcClient),
          ],
        );
        addTearDown(unverifiedContainer.dispose);
        unverifiedContainer.listen(subscriptionProvider, (_, _) {});
        await unverifiedContainer.read(meProvider.future);

        await unverifiedContainer.read(subscriptionProvider.future);

        final unverifiedPurchase = await unverifiedContainer
            .read(subscriptionProvider.notifier)
            .purchaseSelected();
        expect(
          unverifiedPurchase,
          const PurchaseOutcome.failed('store_identity_unverified'),
        );
        final unverifiedRestore = await unverifiedContainer
            .read(subscriptionProvider.notifier)
            .restorePurchases();
        expect(unverifiedRestore, isFalse);
        expect(
          unverifiedContainer.read(subscriptionProvider).value?.errorMessage,
          'store_identity_unverified',
        );
      },
    );

    test(
      'scopes pending state to active userId and clears on account switch, terminal status, or explicit dismiss',
      () async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts.map((p) => p.copyWith(isSandbox: false)).toList(),
          purchaseResult: PurchaseOutcome.purchased,
        );

        var currentUserId = 'user-a';
        var serverStatus = 'inactive';

        when(() => mockHttp.getRequest(HTTPConstants.billingProducts)).thenAnswer(
          (_) async => {'products': <Object>[]},
        );
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer(
          (_) async => {
            'appUserId': currentUserId,
            'isEntitled': false,
            'status': serverStatus,
          },
        );

        final container = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith((_) async => MeModel(id: currentUserId)),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);
        container.listen(subscriptionProvider, (_, _) {});
        await container.read(meProvider.future);

        await container.read(subscriptionProvider.future);
        await container.read(subscriptionProvider.notifier).purchaseSelected();
        await container.read(subscriptionProvider.future);

        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.pending,
        );
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          'user-a',
        );

        // Explicit dismiss clears pending cleanly.
        container.read(subscriptionProvider.notifier).dismissPending();
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.idle,
        );
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          isNull,
        );

        // Enter pending again, then receive terminal status ('expired') -> clears pending with error.
        await container.read(subscriptionProvider.notifier).purchaseSelected();
        await container.read(subscriptionProvider.future);
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.pending,
        );
        serverStatus = 'expired';
        await container.read(subscriptionProvider.notifier).refresh();
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.error,
        );
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          isNull,
        );

        // Enter pending for user-a, then switch to user-b -> user-b must NOT inherit user-a's pending.
        serverStatus = 'inactive';
        await container.read(subscriptionProvider.notifier).purchaseSelected();
        await container.read(subscriptionProvider.future);
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          'user-a',
        );

        currentUserId = 'user-b';
        container.invalidate(meProvider);
        await container.read(meProvider.future);
        final switched = await container.read(subscriptionProvider.future);
        expect(switched.actionState, PurchaseActionState.idle);
        expect(switched.pendingUserId, isNull);
        expect(store.lastConfiguredUserId, 'user-b');
      },
    );

    test(
      'PAY-03: in-flight refresh resolving after dismissPending never restores PurchaseActionState.pending',
      () async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts
              .map((p) => p.copyWith(isSandbox: false))
              .toList(),
          purchaseResult: PurchaseOutcome.purchased,
        );

        Completer<Map<String, dynamic>>? heldStatusResponse;
        final refreshReachedServer = Completer<void>();

        when(() => mockHttp.getRequest(HTTPConstants.billingProducts))
            .thenAnswer((_) async => {'products': <Object>[]});
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) {
          final held = heldStatusResponse;
          if (held != null) {
            heldStatusResponse = null;
            if (!refreshReachedServer.isCompleted) {
              refreshReachedServer.complete();
            }
            return held.future;
          }
          return Future.value({
            'appUserId': 'user-dismiss-race',
            'isEntitled': false,
            'status': 'inactive',
          });
        });

        final container = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith(
              (_) async => const MeModel(id: 'user-dismiss-race'),
            ),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);
        container.listen(subscriptionProvider, (_, _) {});
        await container.read(meProvider.future);
        await container.read(subscriptionProvider.future);

        // Enter pending state.
        await container.read(subscriptionProvider.notifier).purchaseSelected();
        await container.read(subscriptionProvider.future);
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.pending,
        );

        // Start a slow refresh while pending.
        final slowCompleter = Completer<Map<String, dynamic>>();
        heldStatusResponse = slowCompleter;
        final slowRefresh = container
            .read(subscriptionProvider.notifier)
            .refresh();
        await refreshReachedServer.future;

        // User explicitly dismisses pending while the refresh is still in flight.
        container.read(subscriptionProvider.notifier).dismissPending();
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.idle,
        );
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          isNull,
        );

        // Slow refresh resolves with stale inactive status -> must be discarded!
        slowCompleter.complete({
          'appUserId': 'user-dismiss-race',
          'isEntitled': false,
          'status': 'inactive',
        });
        await slowRefresh;

        final afterState = container.read(subscriptionProvider).value!;
        expect(afterState.actionState, PurchaseActionState.idle);
        expect(afterState.pendingUserId, isNull);
      },
    );

    test(
      'PAY-03: slower earlier refresh resolving after a newer active entitlement confirmation never restores pending or stale status',
      () async {
        final mockHttp = _MockHttpApiService();
        final store = _ControlledPurchaseClient(
          offerings: _testProducts
              .map((p) => p.copyWith(isSandbox: false))
              .toList(),
          purchaseResult: PurchaseOutcome.purchased,
        );

        var interceptRefreshCalls = false;
        var refreshCallCount = 0;
        final slowRefreshCompleter = Completer<Map<String, dynamic>>();
        final fastRefreshCompleter = Completer<Map<String, dynamic>>();
        final slowStarted = Completer<void>();
        final fastStarted = Completer<void>();

        when(() => mockHttp.getRequest(HTTPConstants.billingProducts))
            .thenAnswer((_) async => {'products': <Object>[]});
        when(() => mockHttp.getRequest(HTTPConstants.billingSubscription))
            .thenAnswer((_) {
          if (!interceptRefreshCalls) {
            return Future.value({
              'appUserId': 'user-ooo-race',
              'isEntitled': false,
              'status': 'inactive',
            });
          }
          refreshCallCount++;
          if (refreshCallCount == 1) {
            if (!slowStarted.isCompleted) slowStarted.complete();
            return slowRefreshCompleter.future;
          }
          if (!fastStarted.isCompleted) fastStarted.complete();
          return fastRefreshCompleter.future;
        });

        final container = ProviderContainer(
          overrides: [
            subscriptionBrandProvider.overrideWithValue(AppBrand.intronauts),
            meProvider.overrideWith(
              (_) async => const MeModel(id: 'user-ooo-race'),
            ),
            httpApiServiceProvider.overrideWithValue(mockHttp),
            subscriptionPurchaseClientProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);
        container.listen(subscriptionProvider, (_, _) {});
        await container.read(meProvider.future);
        await container.read(subscriptionProvider.future);

        // Enter pending state.
        await container.read(subscriptionProvider.notifier).purchaseSelected();
        await container.read(subscriptionProvider.future);
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.pending,
        );

        // Launch two concurrent refreshes: #1 (slow, stale inactive) and #2 (fast, active!).
        interceptRefreshCalls = true;
        final refresh1 = container
            .read(subscriptionProvider.notifier)
            .refresh();
        await slowStarted.future;

        final refresh2 = container
            .read(subscriptionProvider.notifier)
            .refresh();
        await fastStarted.future;

        // #2 finishes FIRST with active entitlement!
        fastRefreshCompleter.complete({
          'appUserId': 'user-ooo-race',
          'isEntitled': true,
          'activeEntitlements': ['member'],
          'status': 'active',
          'provider': 'revenuecat',
        });
        await refresh2;

        expect(
          container.read(subscriptionProvider).value?.status.isEntitled,
          isTrue,
        );
        expect(
          container.read(subscriptionProvider).value?.actionState,
          PurchaseActionState.purchased,
        );
        expect(
          container.read(subscriptionProvider).value?.pendingUserId,
          isNull,
        );

        // Now #1 (older, slower) finishes late with stale inactive status -> must be discarded!
        slowRefreshCompleter.complete({
          'appUserId': 'user-ooo-race',
          'isEntitled': false,
          'status': 'inactive',
        });
        await refresh1;

        final finalState = container.read(subscriptionProvider).value!;
        expect(finalState.status.isEntitled, isTrue);
        expect(finalState.actionState, isNot(PurchaseActionState.pending));
        expect(finalState.pendingUserId, isNull);
        final service = container.read(subscriptionServiceProvider);
        expect(service.lastStatus.isEntitled, isTrue);
        expect(service.currentStatus.isEntitled, isTrue);
      },
    );
  });
}

class _MockHttpApiService extends Mock implements HttpApiService {}

class _ControlledPurchaseClient implements SubscriptionPurchaseClient {
  _ControlledPurchaseClient({
    required this.offerings,
    this.purchaseResult = PurchaseOutcome.purchased,
    this.restoreResult = false,
  });

  final List<SubscriptionProduct> offerings;
  PurchaseOutcome purchaseResult;
  bool restoreResult;

  int configureCalls = 0;
  int purchaseCalls = 0;
  int restoreCalls = 0;
  int logOutCalls = 0;
  String? lastConfiguredUserId;

  @override
  bool get isSandbox => false;

  @override
  Future<void> configure({required String appUserId}) async {
    configureCalls++;
    lastConfiguredUserId = appUserId;
  }

  @override
  Future<List<SubscriptionProduct>> fetchOfferings() async => offerings;

  @override
  Future<PurchaseOutcome> purchaseProduct(SubscriptionProduct product) async {
    purchaseCalls++;
    return purchaseResult;
  }

  @override
  Future<bool> restorePurchases() async {
    restoreCalls++;
    return restoreResult;
  }

  @override
  Future<void> logOut() async {
    logOutCalls++;
    lastConfiguredUserId = null;
  }
}
