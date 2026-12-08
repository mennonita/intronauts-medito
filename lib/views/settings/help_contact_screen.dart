import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/device_and_app_info/device_and_app_info_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/account/email_link_sheet.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Pantalla de ayuda y contacto general de la marca (Z-15).
///
/// Muestra contacto general de soporte, acceso a vinculación de correo,
/// privacidad/términos y versión de la app. Sin precios ni enlaces de pago.
class HelpContactScreen extends ConsumerWidget {
  const HelpContactScreen({
    super.key,
    this.supportEmailOverride,
  });

  final String? supportEmailOverride;

  String get _supportEmail {
    final override = supportEmailOverride?.trim();
    if (override != null && override.isNotEmpty) return override;
    return 'soporte@${brandHostName()}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    final appInfo = ref.watch(deviceAndAppInfoProvider).value;
    final supportEmail = _supportEmail;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpContactTitle)),
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 680,
          child: ListView(
            key: const ValueKey('help_contact_screen'),
            padding: const EdgeInsets.all(padding24),
            children: [
              Text(
                l10n.helpContactIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: padding24),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withOpacityValue(0.24),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(padding16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.helpContactEmailLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        supportEmail,
                        key: const ValueKey('help_contact_email'),
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: padding12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const ValueKey('help_contact_mailto'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          onPressed: () =>
                              launchURLInBrowser('mailto:$supportEmail'),
                          icon: const Icon(Icons.email_outlined),
                          label: Text(l10n.helpContactSendEmail),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: padding24),
              Text(
                l10n.helpContactAccountSection,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: padding8),
              Card(
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withOpacityValue(0.24),
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      key: const ValueKey('help_contact_email_link'),
                      minTileHeight: 56,
                      leading: const Icon(Icons.alternate_email),
                      title: Text(l10n.moreEmailLinkTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showEmailLinkSheet(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('help_contact_policies'),
                      minTileHeight: 56,
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(l10n.morePrivacyTermsTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PolicyViewerScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (appInfo != null) ...[
                const SizedBox(height: padding24),
                Text(
                  '${l10n.helpContactVersionLabel}: ${appInfo.appVersion} (${brandAppName()})',
                  key: const ValueKey('help_contact_version'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
