import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/providers/bardo/bardo_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/bardo/bardo_list_view.dart';
import 'package:medito/widgets/snackbar_widget.dart';

/// Tarjeta serena de dedicación de mérito en 1 toque al concluir una práctica.
///
/// Solo se muestra cuando existen plegarias del Bardo activas; si la lista está
/// vacía o no disponible se oculta sin ocupar espacio.
class BardoDedicationCard extends ConsumerWidget {
  const BardoDedicationCard({super.key, this.sessionId});

  /// Identificador de la sesión recién concluida para idempotencia.
  final String? sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sanghaAccess = ref.watch(sanghaAccessProvider);
    if (sanghaAccess?.isPaused == true) {
      return const SizedBox.shrink();
    }
    final entriesAsync = ref.watch(bardoEntriesProvider);
    final entries = entriesAsync.value;
    if (entries == null || entries.isEmpty) {
      return const SizedBox.shrink();
    }

    final now = ref.watch(bardoClockProvider)();
    final active = entries.where((entry) => entry.isActiveAt(now)).toList();
    if (active.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        padding16,
        padding8,
        padding16,
        padding16,
      ),
      child: Card(
        key: const ValueKey('bardo_dedication_card'),
        margin: EdgeInsets.zero,
        elevation: 0,
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: theme.colorScheme.outline.withOpacityValue(0.22),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(padding16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.wb_twilight_outlined, color: accent, size: 22),
                  const SizedBox(width: padding8),
                  Expanded(
                    child: Text(
                      l10n.bardoEndScreenTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.bardoEndScreenSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 16,
                  color: muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: padding12),
              for (var i = 0; i < active.length; i++) ...[
                if (i > 0) const Divider(height: padding24),
                _BardoDedicationRow(
                  entry: active[i],
                  now: now,
                  sessionId: sessionId,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BardoDedicationRow extends ConsumerWidget {
  const _BardoDedicationRow({
    required this.entry,
    required this.now,
    required this.sessionId,
  });

  final BardoEntry entry;
  final DateTime now;
  final String? sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);
    final stage = entry.stageAt(now);
    final isPet = entry.subjectKind == BardoSubjectKind.pet;

    return Column(
      key: ValueKey('bardo_end_entry_${entry.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              isPet ? Icons.pets_outlined : Icons.person_outline,
              color: accent,
              size: 20,
            ),
            const SizedBox(width: padding8),
            Expanded(
              child: Text(
                entry.subjectName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (stage != null) ...[
          const SizedBox(height: 4),
          Text(
            stage.isTransitionDay
                ? '${bardoStageDisplayLabel(l10n, stage)} · ${l10n.bardoTransitionDayBadge}'
                : bardoStageDisplayLabel(l10n, stage),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: stage.isTransitionDay ? accent : muted,
              fontWeight: stage.isTransitionDay ? FontWeight.w500 : null,
            ),
          ),
        ],
        const SizedBox(height: padding8),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.bardoMeritCount(entry.meritCount),
                key: ValueKey('bardo_end_merit_count_${entry.id}'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  color: muted,
                ),
              ),
            ),
            const SizedBox(width: padding12),
            if (entry.userDedicated)
              OutlinedButton.icon(
                key: ValueKey('bardo_end_dedicate_${entry.id}'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: accent,
                  side: BorderSide(color: accent.withOpacityValue(0.45)),
                ),
                onPressed: null,
                icon: Icon(Icons.check_circle_outline, color: accent),
                label: Text(
                  l10n.bardoDedicatedDone,
                  style: TextStyle(color: accent, fontSize: 16),
                ),
              )
            else
              FilledButton.tonalIcon(
                key: ValueKey('bardo_end_dedicate_${entry.id}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () async {
                  try {
                    await ref
                        .read(bardoEntriesProvider.notifier)
                        .dedicateMerit(entry.id, sessionId: sessionId);
                  } catch (_) {
                    if (context.mounted) {
                      showSnackBar(context, l10n.socialTryAgain);
                    }
                  }
                },
                icon: const Icon(Icons.volunteer_activism_outlined),
                label: Text(
                  l10n.bardoDedicateButton,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
