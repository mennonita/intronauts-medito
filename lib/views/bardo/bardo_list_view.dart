import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/providers/bardo/bardo_provider.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/utils/bardo_cycle.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/bardo/bardo_create_sheet.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/snackbar_widget.dart';

/// Etiqueta compasiva de la etapa del Bardo para mostrar en tarjetas y listas.
String bardoStageDisplayLabel(AppLocalizations l10n, BardoStageComputed stage) {
  switch (stage.stage) {
    case BardoStageKind.immediate:
      return l10n.bardoStageImmediate;
    case BardoStageKind.unconscious:
      return l10n.bardoStageUnconscious;
    case BardoStageKind.bardoCycle:
      return l10n.bardoStageCycle(stage.cycleNumber ?? 1, stage.dayNumber);
    case BardoStageKind.archived:
      return stage.stageLabel;
  }
}

/// Lista serena y accesible de plegarias del Bardo activas con dedicación en 1 toque.
class BardoListView extends ConsumerWidget {
  const BardoListView({super.key, this.initialTimezone});

  /// Zona horaria IANA opcional para el formulario de alta (útil en pruebas).
  final String? initialTimezone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bardoEnabled = ref.watch(featuresProvider.select((f) => f.bardo));
    if (!bardoEnabled) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.bardoTitle)),
        body: AdaptivePageBody(
          maxWidth: 760,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                key: const ValueKey('bardo_feature_disabled'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wb_twilight_outlined,
                    size: 48,
                    color: context.brandAccent,
                  ),
                  const SizedBox(height: padding16),
                  Text(
                    l10n.bardoEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 18,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final entriesAsync = ref.watch(bardoEntriesProvider);
    final now = ref.watch(bardoClockProvider)();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bardoTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('bardo_add_button'),
        onPressed: () {
          if (!ref.read(featuresProvider).bardo) return;
          showBardoCreateSheet(context, initialTimezone: initialTimezone);
        },
        icon: const Icon(Icons.add),
        label: Text(l10n.bardoAddButton),
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: entriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.socialTryAgain,
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: padding12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => ref.invalidate(bardoEntriesProvider),
                    child: Text(l10n.socialTryAgain),
                  ),
                ],
              ),
            ),
          ),
          data: (entries) {
            final active = entries
                .where((entry) => entry.isActiveAt(now))
                .toList();
            if (active.isEmpty) {
              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(bardoEntriesProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(padding24),
                  children: [
                    const SizedBox(height: 32),
                    Icon(
                      Icons.wb_twilight_outlined,
                      size: 48,
                      color: context.brandAccent,
                    ),
                    const SizedBox(height: padding16),
                    Text(
                      l10n.bardoEmpty,
                      key: const ValueKey('bardo_empty_state'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 18,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(bardoEntriesProvider.notifier).refresh(),
              child: ListView.builder(
                key: const ValueKey('bardo_list'),
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  96,
                ),
                itemCount: active.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: padding16),
                      child: Text(
                        l10n.bardoSubtitle,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 18,
                          height: 1.4,
                          color: theme.colorScheme.onSurface.withOpacityValue(
                            0.75,
                          ),
                        ),
                      ),
                    );
                  }
                  final entry = active[index - 1];
                  return BardoEntryCard(entry: entry, now: now);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tarjeta compasiva para una plegaria del Bardo con etapa y dedicación en 1 toque.
class BardoEntryCard extends ConsumerWidget {
  const BardoEntryCard({super.key, required this.entry, required this.now});

  final BardoEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bardoEnabled = ref.watch(featuresProvider.select((f) => f.bardo));
    final stage = entry.stageAt(now);
    final isTransitionDay = stage?.isTransitionDay ?? false;
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);
    final isPet = entry.subjectKind == BardoSubjectKind.pet;

    return Card(
      key: ValueKey('bardo_entry_${entry.id}'),
      margin: const EdgeInsets.only(bottom: padding12),
      elevation: 0,
      color: isTransitionDay
          ? accent.withOpacityValue(0.08)
          : theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isTransitionDay
              ? accent.withOpacityValue(0.65)
              : theme.colorScheme.outline.withOpacityValue(0.22),
          width: isTransitionDay ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    isPet ? Icons.pets_outlined : Icons.person_outline,
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: padding12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.subjectName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isPet
                            ? l10n.bardoSubjectPet
                            : l10n.bardoSubjectPerson,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (stage != null) ...[
              const SizedBox(height: padding12),
              Wrap(
                spacing: padding8,
                runSpacing: padding8,
                children: [
                  _BardoBadge(
                    key: ValueKey('bardo_stage_badge_${entry.id}'),
                    label: bardoStageDisplayLabel(l10n, stage),
                    background: theme.colorScheme.surfaceContainerHighest,
                    foreground: theme.colorScheme.onSurface,
                  ),
                  if (isTransitionDay)
                    _BardoBadge(
                      key: ValueKey('bardo_transition_badge_${entry.id}'),
                      label: l10n.bardoTransitionDayBadge,
                      background: accent.withOpacityValue(0.18),
                      foreground: accent,
                      icon: Icons.auto_awesome_outlined,
                    ),
                ],
              ),
            ],
            if (entry.relationNote != null &&
                entry.relationNote!.trim().isNotEmpty) ...[
              const SizedBox(height: padding12),
              Text(
                entry.relationNote!,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 18,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: padding16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.bardoMeritCount(entry.meritCount),
                    key: ValueKey('bardo_merit_count_${entry.id}'),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      color: muted,
                    ),
                  ),
                ),
                const SizedBox(width: padding12),
                if (entry.userDedicated)
                  OutlinedButton.icon(
                    key: ValueKey('bardo_dedicate_button_${entry.id}'),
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
                    key: ValueKey('bardo_dedicate_button_${entry.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: !bardoEnabled
                        ? null
                        : () async {
                            if (!ref.read(featuresProvider).bardo) return;
                            try {
                              await ref
                                  .read(bardoEntriesProvider.notifier)
                                  .dedicateMerit(entry.id);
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
        ),
      ),
    );
  }
}

class _BardoBadge extends StatelessWidget {
  const _BardoBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
