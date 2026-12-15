import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';

/// Vista diurna: contador persistente de pausas de naturaleza ilusoria (`DY-11`),
/// pausa contemplativa opcional de 15 s y 4 objetivos congelados de Memoria
/// Prospectiva (LaBerge).
class DreamDaytimePracticeView extends ConsumerStatefulWidget {
  const DreamDaytimePracticeView({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  ConsumerState<DreamDaytimePracticeView> createState() =>
      _DreamDaytimePracticeViewState();
}

class _DreamDaytimePracticeViewState
    extends ConsumerState<DreamDaytimePracticeView> {
  String? _ensureRequestedDate;
  bool _incrementing = false;
  final Set<String> _updatingTargets = <String>{};

  bool _pauseExpanded = false;
  int _promptIndex = 0;
  int _pauseRemainingSeconds = 0;
  bool _pauseCompleted = false;
  Timer? _pauseTimer;

  @override
  void dispose() {
    _pauseTimer?.cancel();
    super.dispose();
  }

  void _triggerEnsureIfNeeded(String todayDate, DreamYogaProspectiveDay? day) {
    if (day != null || _ensureRequestedDate == todayDate) return;
    _ensureRequestedDate = todayDate;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref
            .read(dreamYogaProspectiveDayProvider(todayDate).notifier)
            .ensureDay();
      } catch (_) {
        if (mounted && _ensureRequestedDate == todayDate) {
          _ensureRequestedDate = null;
        }
      }
    });
  }

  Future<void> _handleIncrementCheck(String todayDate) async {
    if (_incrementing) return;
    final l10n = AppLocalizations.of(context)!;
    final guard = ref.read(dreamYogaSessionGuardProvider);
    if (guard.isAwaitingMeConfirmation) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSessionSyncing)),
      );
      return;
    }

    setState(() => _incrementing = true);
    try {
      await ref
          .read(dreamYogaProspectiveDayProvider(todayDate).notifier)
          .incrementDaytimeCheck();
      ref.invalidate(dreamYogaPatternsProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _incrementing = false);
    }
  }

  Future<void> _handleUpdateTarget(
    String todayDate,
    String targetId,
    DreamProspectiveTargetStatus status,
  ) async {
    if (_updatingTargets.contains(targetId)) return;
    final l10n = AppLocalizations.of(context)!;
    final guard = ref.read(dreamYogaSessionGuardProvider);
    if (guard.isAwaitingMeConfirmation) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSessionSyncing)),
      );
      return;
    }

    setState(() => _updatingTargets.add(targetId));
    try {
      await ref
          .read(dreamYogaProspectiveDayProvider(todayDate).notifier)
          .updateTarget(targetId, status);
      ref.invalidate(dreamYogaPatternsProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingTargets.remove(targetId));
    }
  }

  void _startContemplationPause() {
    _pauseTimer?.cancel();
    setState(() {
      _pauseExpanded = true;
      _pauseRemainingSeconds = 15;
      _pauseCompleted = false;
    });
    _pauseTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_pauseRemainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _pauseRemainingSeconds = 0;
          _pauseCompleted = true;
        });
      } else {
        setState(() => _pauseRemainingSeconds--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    final todayDate = dreamYogaFormatLocalDate(
      ref.watch(dreamYogaClockProvider)(),
    );

    final dayAsync = ref.watch(dreamYogaProspectiveDayProvider(todayDate));
    final config = ref.watch(dreamYogaConfigProvider).value;
    final settings = ref.watch(dreamYogaSettingsProvider).value;

    if (dayAsync is AsyncData<DreamYogaProspectiveDay?>) {
      _triggerEnsureIfNeeded(todayDate, dayAsync.value);
    }

    final prompts = config?.daytimePrompts ?? const <DreamDaytimePrompt>[];
    final currentPrompt = prompts.isNotEmpty
        ? prompts[_promptIndex % prompts.length]
        : null;

    return ListView(
      key: const ValueKey('dream_daytime_practice_view'),
      padding: const EdgeInsets.fromLTRB(padding16, padding8, padding16, 96),
      children: [
        dayAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(padding20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.dreamYogaLoadError, textAlign: TextAlign.center),
                  const SizedBox(height: padding12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      _ensureRequestedDate = null;
                      ref.invalidate(
                        dreamYogaProspectiveDayProvider(todayDate),
                      );
                    },
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (day) {
            if (day == null) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1) Tarjeta del contador persistente de pausas de naturaleza ilusoria.
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: accent.withOpacityValue(0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(padding16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.wb_sunny_outlined, color: accent),
                            const SizedBox(width: padding8),
                            Expanded(
                              child: Text(
                                l10n.dreamYogaDaytimeCounterTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.dreamYogaDaytimeChecksToday(
                            day.daytimeChecksCount,
                          ),
                          key: const ValueKey('dream_daytime_checks_count'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: padding12),
                        FilledButton.icon(
                          key: const ValueKey('dream_daytime_check_button'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          onPressed: _incrementing
                              ? null
                              : () => _handleIncrementCheck(todayDate),
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: Text(l10n.dreamYogaDaytimeCheckCta),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          key: const ValueKey('dream_daytime_pause_toggle'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setState(() => _pauseExpanded = !_pauseExpanded),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  _pauseExpanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  color: muted,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.dreamYogaDaytimePauseTitle,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_pauseExpanded) ...[
                          const SizedBox(height: padding8),
                          if (currentPrompt != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(padding12),
                              decoration: BoxDecoration(
                                color: accent.withOpacityValue(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                currentPrompt.text,
                                key: const ValueKey(
                                  'dream_daytime_prompt_text',
                                ),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  height: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (_pauseRemainingSeconds > 0)
                            Text(
                              l10n.dreamYogaDaytimePauseRemaining(
                                _pauseRemainingSeconds,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          else if (_pauseCompleted)
                            Text(
                              l10n.dreamYogaDaytimePauseDone,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: accent,
                              ),
                            ),
                          const SizedBox(height: padding8),
                          Wrap(
                            spacing: padding8,
                            runSpacing: padding8,
                            children: [
                              OutlinedButton.icon(
                                key: const ValueKey(
                                  'dream_daytime_pause_15s_button',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _startContemplationPause,
                                icon: const Icon(Icons.timer_outlined),
                                label: Text(l10n.dreamYogaDaytimePauseStart),
                              ),
                              if (prompts.length > 1)
                                TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _promptIndex++),
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: Text(l10n.dreamYogaDaytimeNextPrompt),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: padding16),

                // 2) 4 Objetivos diarios de Memoria Prospectiva (LaBerge).
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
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
                      children: [
                        Text(
                          l10n.dreamYogaProspectiveTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.dreamYogaProspectiveSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: padding14),
                        for (var i = 0; i < day.targets.length; i++) ...[
                          if (i > 0) const Divider(height: 24),
                          _ProspectiveTargetTile(
                            key: ValueKey('dream_target_${day.targets[i].id}'),
                            index: i + 1,
                            target: day.targets[i],
                            busy: _updatingTargets.contains(day.targets[i].id),
                            accent: accent,
                            onSelectStatus: (status) => _handleUpdateTarget(
                              todayDate,
                              day.targets[i].id,
                              status,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: padding16),

        // 3) Resumen de ventana de recordatorios diurnos + acceso a Ajustes.
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outline.withOpacityValue(0.22),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: padding16,
              vertical: padding8,
            ),
            leading: Icon(Icons.notifications_outlined, color: accent),
            title: Text(l10n.dreamYogaDaytimeRemindersCardTitle),
            subtitle: Text(
              settings != null && settings.daytimeCuesEnabled
                  ? l10n.dreamYogaDaytimeRemindersSummary(
                      settings.daytimeCuesPerDay,
                      settings.daytimeWindowStartHour,
                      settings.daytimeWindowEndHour,
                    )
                  : l10n.dreamYogaDaytimeRemindersOff,
            ),
            trailing: widget.onOpenSettings != null
                ? TextButton(
                    key: const ValueKey('dream_daytime_open_settings'),
                    onPressed: widget.onOpenSettings,
                    child: Text(l10n.dreamYogaAdjustSettings),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _ProspectiveTargetTile extends StatelessWidget {
  const _ProspectiveTargetTile({
    super.key,
    required this.index,
    required this.target,
    required this.busy,
    required this.accent,
    required this.onSelectStatus,
  });

  final int index;
  final DreamProspectiveTarget target;
  final bool busy;
  final Color accent;
  final ValueChanged<DreamProspectiveTargetStatus> onSelectStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$index. ${target.text}',
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: padding8,
          runSpacing: padding8,
          children: [
            for (final status in DreamProspectiveTargetStatus.values)
              ChoiceChip(
                key: ValueKey('dream_target_${status.wire}_${target.id}'),
                label: Text(dreamProspectiveStatusLabel(l10n, status)),
                selected: target.status == status,
                selectedColor: status == DreamProspectiveTargetStatus.hit
                    ? accent.withOpacityValue(0.24)
                    : null,
                onSelected: busy ? null : (_) => onSelectStatus(status),
              ),
          ],
        ),
      ],
    );
  }
}
