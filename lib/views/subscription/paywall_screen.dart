import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/subscription/subscription_models.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/radio_option_card.dart';

/// Pantalla de membresía y suscripción in-app exclusiva de Intronauts.
///
/// Cumplimiento estricto Apple / Google México: cuando la marca efectiva es
/// [AppBrand.casaTibet], el widget se corta inmediatamente y muestra un
/// respaldo vacío seguro sin precios, botones de compra ni textos promocionales.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.brandOverride});

  final AppBrand? brandOverride;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final effectiveBrand =
        widget.brandOverride ?? ref.read(subscriptionBrandProvider);
    if (effectiveBrand == AppBrand.casaTibet) return;
    final current = ref.read(subscriptionProvider).value;
    if (current != null &&
        !current.status.isEntitled &&
        current.actionState == PurchaseActionState.pending) {
      ref.read(subscriptionProvider.notifier).refresh();
    }
  }

  void _openPolicies(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PolicyViewerScreen(initialTab: PolicyTab.terms),
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleFeedback(
    BuildContext context,
    AppLocalizations l10n,
    SubscriptionState? previous,
    SubscriptionState next,
  ) {
    if (next.actionSequence == 0) return;
    if (previous != null && previous.actionSequence == next.actionSequence) {
      return;
    }

    final message = switch (next.actionState) {
      PurchaseActionState.purchased => l10n.paywallPurchaseSuccess,
      PurchaseActionState.restored => l10n.paywallRestoreSuccess,
      PurchaseActionState.cancelled => l10n.paywallPurchaseCancelled,
      PurchaseActionState.pending => l10n.paywallPurchasePending,
      PurchaseActionState.error => l10n.paywallPurchaseError,
      PurchaseActionState.idle when next.restoreFoundNone =>
        l10n.paywallRestoreNone,
      _ => null,
    };

    if (message != null) {
      _showSnackBar(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBrand =
        widget.brandOverride ?? ref.watch(subscriptionBrandProvider);
    if (effectiveBrand == AppBrand.casaTibet) {
      return const Scaffold(
        key: ValueKey('paywall_brand_blocked'),
        body: SizedBox.shrink(),
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    ref.listen<AsyncValue<SubscriptionState>>(subscriptionProvider, (
      previous,
      next,
    ) {
      final nextData = next.value;
      if (nextData == null) return;
      _handleFeedback(context, l10n, previous?.value, nextData);
    });

    final subscriptionAsync = ref.watch(subscriptionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paywallTitle)),
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 640,
          child: subscriptionAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                key: ValueKey('paywall_loading_indicator'),
              ),
            ),
            error: (_, _) => _PaywallErrorView(
              message: l10n.paywallPurchaseError,
              retryLabel: l10n.tryAgainButton,
              onRetry: () => ref.read(subscriptionProvider.notifier).refresh(),
            ),
            data: (subState) => ListView(
              key: const ValueKey('paywall_screen'),
              padding: const EdgeInsets.all(padding24),
              children: [
                if (subState.isSandbox) ...[
                  _SandboxBanner(
                    message: l10n.paywallSandboxNotice,
                    accent: accent,
                  ),
                  const SizedBox(height: padding16),
                ],
                if (subState.status.isEntitled)
                  _ActiveMembershipCard(
                    title: l10n.paywallActiveTitle,
                    body: l10n.paywallActiveBody,
                    accent: accent,
                    muted: muted,
                  )
                else ...[
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 48,
                    color: accent,
                  ),
                  const SizedBox(height: padding16),
                  Text(
                    l10n.paywallHeadline,
                    key: const ValueKey('paywall_headline'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: padding12),
                  Text(
                    l10n.paywallSubtitle,
                    key: const ValueKey('paywall_subtitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: padding24),
                  _BenefitRow(
                    key: const ValueKey('paywall_benefit_modular'),
                    text: l10n.paywallBenefitModular,
                    accent: accent,
                  ),
                  const SizedBox(height: padding12),
                  _BenefitRow(
                    key: const ValueKey('paywall_benefit_journeys'),
                    text: l10n.paywallBenefitJourneys,
                    accent: accent,
                  ),
                  const SizedBox(height: padding12),
                  _BenefitRow(
                    key: const ValueKey('paywall_benefit_sync'),
                    text: l10n.paywallBenefitSync,
                    accent: accent,
                  ),
                  const SizedBox(height: padding24),
                  if (subState.products.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: padding16),
                      child: Text(
                        l10n.paywallNoPlans,
                        key: const ValueKey('paywall_no_plans'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                    )
                  else ...[
                    for (final product in subState.products) ...[
                      _PlanOptionCard(
                        key: ValueKey('paywall_plan_${product.id}'),
                        product: product,
                        selected: subState.selectedProduct?.id == product.id,
                        enabled: !subState.isBusy,
                        accent: accent,
                        onTap: () => ref
                            .read(subscriptionProvider.notifier)
                            .selectProduct(product.id),
                      ),
                      const SizedBox(height: padding12),
                    ],
                  ],
                  const SizedBox(height: padding12),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      key: const ValueKey('paywall_subscribe_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                      ),
                      onPressed:
                          subState.isBusy || subState.selectedProduct == null
                          ? null
                          : () => ref
                                .read(subscriptionProvider.notifier)
                                .purchaseSelected(),
                      child:
                          subState.actionState == PurchaseActionState.purchasing
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : Text(l10n.paywallCtaSubscribe),
                    ),
                  ),
                  const SizedBox(height: padding12),
                  Center(
                    child: TextButton(
                      key: const ValueKey('paywall_restore_button'),
                      onPressed: subState.isBusy
                          ? null
                          : () => ref
                                .read(subscriptionProvider.notifier)
                                .restorePurchases(),
                      child:
                          subState.actionState == PurchaseActionState.restoring
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(width: padding8),
                                Text(l10n.paywallRestoring),
                              ],
                            )
                          : Text(l10n.paywallRestoreButton),
                    ),
                  ),
                ],
                const SizedBox(height: padding16),
                Text(
                  l10n.paywallLegalNote,
                  key: const ValueKey('paywall_legal_note'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: padding8),
                Center(
                  child: TextButton(
                    key: const ValueKey('paywall_terms_link'),
                    onPressed: () => _openPolicies(context),
                    child: Text(l10n.paywallTermsLink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SandboxBanner extends StatelessWidget {
  const _SandboxBanner({required this.message, required this.accent});

  final String message;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('paywall_sandbox_banner'),
      padding: const EdgeInsets.all(padding12),
      decoration: BoxDecoration(
        color: accent.withOpacityValue(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacityValue(0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.science_outlined, size: 20, color: accent),
          const SizedBox(width: padding12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveMembershipCard extends StatelessWidget {
  const _ActiveMembershipCard({
    required this.title,
    required this.body,
    required this.accent,
    required this.muted,
  });

  final String title;
  final String body;
  final Color accent;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('paywall_active_card'),
      padding: const EdgeInsets.all(padding24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 1.5),
      ),
      child: Column(
        children: [
          Icon(Icons.verified_outlined, size: 48, color: accent),
          const SizedBox(height: padding16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: padding12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({super.key, required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.check_circle_outline, size: 20, color: accent),
        ),
        const SizedBox(width: padding12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  const _PlanOptionCard({
    super.key,
    required this.product,
    required this.selected,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final SubscriptionProduct product;
  final bool selected;
  final bool enabled;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final border = selected ? accent : onSurface.withOpacityValue(0.14);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '${product.title} ${product.displayPrice}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(padding16),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withOpacityValue(0.06)
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border,
                width: selected ? 1.75 : 1.25,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RadioDot(selected: selected, accent: accent),
                const SizedBox(width: padding12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (product.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          product.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: onSurface.withOpacityValue(0.72),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (product.displayPrice.trim().isNotEmpty) ...[
                  const SizedBox(width: padding12),
                  Text(
                    product.displayPrice,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected ? accent : onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaywallErrorView extends StatelessWidget {
  const _PaywallErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(padding24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 40,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: padding16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: padding16),
            FilledButton(
              key: const ValueKey('paywall_retry_button'),
              onPressed: onRetry,
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
