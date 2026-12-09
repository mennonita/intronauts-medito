import 'package:flutter/material.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/teachings_calendar_view.dart';
import 'package:medito/views/community/texts_list_view.dart';
import 'package:medito/views/timer/timer_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Pantalla neutral cuando el acceso de alumno en una sangha está pausado.
///
/// Cumplimiento App Store / Google Play México: muestra únicamente estado
/// neutral e información general de contacto de coordinación, manteniendo
/// abiertas las herramientas públicas (temporizador, calendario y sadhanas),
/// sin precios, cuotas, pagos ni enlaces de cobro.
class PausedMembershipScreen extends StatelessWidget {
  const PausedMembershipScreen({
    super.key,
    this.title,
    this.pausedSanghas = const [],
    this.showAppBar = true,
    this.onOpenTimer,
    this.onOpenCalendar,
    this.onOpenSadhanas,
  });

  final String? title;
  final List<PausedSanghaContact> pausedSanghas;
  final bool showAppBar;
  final VoidCallback? onOpenTimer;
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onOpenSadhanas;

  void _defaultOpen(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);

    return Scaffold(
      appBar: showAppBar
          ? AppBar(title: Text(title ?? l10n.pausedMembershipTitle))
          : null,
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 680,
          child: ListView(
            key: const ValueKey('paused_membership_screen'),
            padding: const EdgeInsets.all(padding24),
            children: [
              Icon(
                Icons.pause_circle_outline,
                size: 48,
                color: theme.colorScheme.onSurface.withOpacityValue(0.7),
              ),
              const SizedBox(height: padding16),
              Text(
                l10n.pausedMembershipTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: padding12),
              Text(
                l10n.pausedMembershipBody,
                key: const ValueKey('paused_membership_body'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: muted,
                  height: 1.5,
                ),
              ),
              if (pausedSanghas.isNotEmpty) ...[
                const SizedBox(height: padding24),
                Text(
                  l10n.pausedMembershipContactsTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding12),
                for (final sangha in pausedSanghas)
                  _SanghaContactCard(sangha: sangha),
              ],
              const SizedBox(height: padding24),
              Text(
                l10n.pausedMembershipPublicToolsTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: padding12),
              _PublicToolButton(
                key: const ValueKey('paused_open_timer'),
                icon: Icons.timer_outlined,
                label: l10n.pausedMembershipOpenTimer,
                onTap:
                    onOpenTimer ??
                    () => _defaultOpen(
                      context,
                      const TimerView(source: 'paused_membership'),
                    ),
              ),
              const SizedBox(height: padding8),
              _PublicToolButton(
                key: const ValueKey('paused_open_calendar'),
                icon: Icons.event_outlined,
                label: l10n.pausedMembershipOpenCalendar,
                onTap:
                    onOpenCalendar ??
                    () => _defaultOpen(context, const TeachingsCalendarView()),
              ),
              const SizedBox(height: padding8),
              _PublicToolButton(
                key: const ValueKey('paused_open_sadhanas'),
                icon: Icons.menu_book_outlined,
                label: l10n.pausedMembershipOpenSadhanas,
                onTap:
                    onOpenSadhanas ??
                    () => _defaultOpen(context, const TextsListView()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SanghaContactCard extends StatelessWidget {
  const _SanghaContactCard({required this.sangha});

  final PausedSanghaContact sangha;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);
    final email = sangha.contactEmail?.trim();
    final phone = sangha.contactPhone?.trim();
    final coordinator = sangha.contactName?.trim();
    final note = sangha.contactNote?.trim();

    return Card(
      key: ValueKey('paused_sangha_contact_${sangha.id}'),
      margin: const EdgeInsets.only(bottom: padding12),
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
              sangha.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (coordinator != null && coordinator.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '${l10n.pausedMembershipContactCoordinator}: $coordinator',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ],
            if (email != null && email.isNotEmpty) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => launchURLInBrowser('mailto:$email'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (phone != null && phone.isNotEmpty) ...[
              const SizedBox(height: 4),
              InkWell(
                onTap: () => launchURLInBrowser('tel:$phone'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(phone, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: muted,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PublicToolButton extends StatelessWidget {
  const _PublicToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
