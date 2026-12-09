import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/widgets/open_external.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Pantalla de apoyo voluntario puro (`dana` / donativo voluntario, D-02).
///
/// Cumplimiento App Store / Google Play México: explica la generosidad
/// voluntaria hacia la organización sin ofrecer beneficios digitales, funciones
/// adicionales ni cambios de acceso en la app. Abre la URL externa configurada
/// solo al toque explícito del usuario.
class ContextualDonationScreen extends ConsumerWidget {
  const ContextualDonationScreen({
    super.key,
    this.donationUri,
    this.brandNameOverride,
  });

  final Uri? donationUri;
  final String? brandNameOverride;

  Uri? _resolveDonationUri(WidgetRef ref) {
    if (donationUri != null) {
      return donationUri!.scheme == 'https' && donationUri!.host.isNotEmpty
          ? donationUri
          : null;
    }
    final fromFeatures = ref.watch(featuresProvider).donationUri;
    if (fromFeatures != null) return fromFeatures;
    final fromEnv = Uri.tryParse(donationBaseUrl.trim());
    if (fromEnv != null &&
        fromEnv.scheme == 'https' &&
        fromEnv.host.isNotEmpty) {
      return fromEnv;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);
    final brandName = brandNameOverride ?? brandAppName();
    final targetUri = _resolveDonationUri(ref);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.contextualDonationTitle)),
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 640,
          child: ListView(
            key: const ValueKey('contextual_donation_screen'),
            padding: const EdgeInsets.all(padding24),
            children: [
              Icon(
                Icons.volunteer_activism_outlined,
                size: 48,
                color: context.brandAccent,
              ),
              const SizedBox(height: padding16),
              Text(
                l10n.contextualDonationHeading,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: padding16),
              Text(
                l10n.contextualDonationBody(brandName),
                key: const ValueKey('contextual_donation_body'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 17,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: padding12),
              Text(
                l10n.contextualDonationNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: padding24),
              if (targetUri != null)
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    key: const ValueKey('contextual_donation_open_button'),
                    onPressed: () => openExternal(
                      context,
                      ref.read(externalUrlLauncherProvider),
                      targetUri,
                    ),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(l10n.contextualDonationOpenButton),
                  ),
                )
              else
                Text(
                  l10n.contextualDonationNotConfigured,
                  key: const ValueKey('contextual_donation_not_configured'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
