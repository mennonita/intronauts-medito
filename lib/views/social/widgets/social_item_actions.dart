import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/social/widgets/social_messages.dart';

/// Nombre del autor con sus insignias y la fecha. `author` nulo = anónimo.
class SocialAuthorLine extends StatelessWidget {
  const SocialAuthorLine({
    super.key,
    required this.author,
    required this.date,
    this.trailing,
  });

  final SocialAuthor? author;
  final DateTime date;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.65);
    final who = author;
    return Row(
      children: [
        Flexible(
          child: Text(
            who?.name ?? l10n.socialAnonymousAuthor,
            style: theme.textTheme.titleSmall?.copyWith(
              fontStyle: who == null ? FontStyle.italic : null,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (who?.verified ?? false) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.verified_outlined,
            size: 16,
            color: context.brandAccent,
            semanticLabel: l10n.socialVerifiedBadge,
          ),
        ],
        if (who?.staff ?? false) ...[
          const SizedBox(width: 6),
          SocialStaffBadge(label: l10n.socialStaffBadge),
        ],
        const SizedBox(width: 8),
        Text(
          formatShortDate(context, date),
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// Insignia «Equipo»: la pone el servidor y ningún miembro la puede tener.
class SocialStaffBadge extends StatelessWidget {
  const SocialStaffBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('social_staff_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: context.brandAccent.withOpacityValue(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(color: context.brandAccent),
      ),
    );
  }
}

/// Menú «⋮» de un elemento con las acciones que le corresponden (CM-16).
class SocialItemMenu extends StatelessWidget {
  const SocialItemMenu({
    super.key,
    required this.actions,
    required this.onSelected,
  });

  final Set<SocialItemAction> actions;
  final ValueChanged<SocialItemAction> onSelected;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    String label(SocialItemAction action) => switch (action) {
      SocialItemAction.report => l10n.socialReport,
      SocialItemAction.block => l10n.socialBlock,
      SocialItemAction.delete => l10n.socialDelete,
    };
    return PopupMenuButton<SocialItemAction>(
      key: const ValueKey('social_item_menu'),
      tooltip: l10n.socialMenuTooltip,
      icon: const Icon(Icons.more_vert),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final action in SocialItemAction.values)
          if (actions.contains(action))
            PopupMenuItem(
              key: ValueKey('social_action_${action.name}'),
              value: action,
              child: Text(label(action)),
            ),
      ],
    );
  }
}

/// Pide confirmación y regresa si la persona aceptó.
Future<bool> confirmSocialDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  Key? confirmKey,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.socialCancel),
        ),
        TextButton(
          key: confirmKey ?? const ValueKey('social_confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return accepted ?? false;
}

/// «Eliminar» con confirmación. [delete] hace la petición.
Future<void> deleteSocialItem(
  BuildContext context,
  Future<void> Function() delete,
) async {
  final l10n = AppLocalizations.of(context)!;
  final ok = await confirmSocialDialog(
    context,
    title: l10n.socialDeleteConfirmTitle,
    body: l10n.socialDeleteConfirmBody,
    confirm: l10n.socialDelete,
  );
  if (!ok || !context.mounted) return;
  try {
    await delete();
    if (context.mounted) showSocialSnack(context, l10n.socialDeleted);
  } catch (e) {
    if (context.mounted) {
      showSocialSnack(context, socialErrorMessage(context, e));
    }
  }
}

/// «Salir de la comunidad» con confirmación. Al terminar cierra solo la
/// pantalla desde donde se pidió, si sigue abierta (CM-73). [onBusy] avisa
/// cuándo empieza y, si falla, cuándo termina.
Future<void> leaveSocialCommunity(
  BuildContext context,
  WidgetRef ref, {
  ValueChanged<bool>? onBusy,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final ok = await confirmSocialDialog(
    context,
    title: l10n.socialLeaveConfirmTitle,
    body: l10n.socialLeaveConfirmBody,
    confirm: l10n.socialLeaveConfirm,
    confirmKey: const ValueKey('social_leave_confirm'),
  );
  if (!ok || !context.mounted) return;
  final route = ModalRoute.of(context);
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final profile = ref.read(socialProfileProvider.notifier);
  onBusy?.call(true);
  try {
    await profile.leave();
    messenger?.showSnackBar(SnackBar(content: Text(l10n.socialLeft)));
    if (route != null && route.isActive) {
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    }
  } catch (e) {
    onBusy?.call(false);
    if (context.mounted) {
      showSocialSnack(context, socialErrorMessage(context, e));
    }
  }
}

/// «Bloquear a esta persona» con confirmación.
Future<void> blockSocialAuthor(
  BuildContext context,
  WidgetRef ref,
  SocialAuthor author,
) async {
  final l10n = AppLocalizations.of(context)!;
  final ok = await confirmSocialDialog(
    context,
    title: l10n.socialBlockConfirmTitle(author.name),
    body: l10n.socialBlockConfirmBody,
    confirm: l10n.socialBlockConfirm,
  );
  if (!ok || !context.mounted) return;
  try {
    await ref.read(socialActionsProvider).setBlock(author.id, on: true);
    if (context.mounted) {
      showSocialSnack(context, l10n.socialBlocked(author.name));
    }
  } catch (e) {
    if (context.mounted) {
      showSocialSnack(context, socialErrorMessage(context, e));
    }
  }
}

/// Hoja «Reportar»: motivo y una nota opcional.
Future<void> reportSocialItem(
  BuildContext context, {
  required SocialReportTarget target,
  required String id,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SocialReportSheet(target: target, id: id),
  );
}

class SocialReportSheet extends ConsumerStatefulWidget {
  const SocialReportSheet({super.key, required this.target, required this.id});

  final SocialReportTarget target;
  final String id;

  @override
  ConsumerState<SocialReportSheet> createState() => _SocialReportSheetState();
}

class _SocialReportSheetState extends ConsumerState<SocialReportSheet> {
  SocialReportReason? _reason;
  final _note = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(socialActionsProvider)
          .report(
            target: widget.target,
            id: widget.id,
            reason: reason,
            note: _note.text,
          );
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.socialReported)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = socialErrorMessage(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    String label(SocialReportReason r) => switch (r) {
      SocialReportReason.spam => l10n.socialReportReasonSpam,
      SocialReportReason.abuse => l10n.socialReportReasonAbuse,
      SocialReportReason.impersonation => l10n.socialReportReasonImpersonation,
      SocialReportReason.sensitive => l10n.socialReportReasonSensitive,
      SocialReportReason.other => l10n.socialReportReasonOther,
    };
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(padding16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.socialReportTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: padding8),
              Text(l10n.socialReportIntro),
              const SizedBox(height: padding8),
              RadioGroup<SocialReportReason>(
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
                child: Column(
                  children: [
                    for (final reason in SocialReportReason.values)
                      RadioListTile<SocialReportReason>(
                        key: ValueKey('social_report_reason_${reason.wire}'),
                        value: reason,
                        title: Text(label(reason)),
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
              TextField(
                key: const ValueKey('social_report_note'),
                controller: _note,
                maxLength: 500,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: l10n.socialReportNoteHint,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: padding8),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              FilledButton(
                key: const ValueKey('social_report_send'),
                onPressed: _reason == null || _sending ? null : _send,
                child: Text(l10n.socialReportSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
