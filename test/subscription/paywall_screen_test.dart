import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/views/subscription/paywall_screen.dart';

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
}
