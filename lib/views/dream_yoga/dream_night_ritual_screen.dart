import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/views/community/text_reader_view.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';
import 'package:medito/views/track/track_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Ritual nocturno paso a paso en modo ultra-oscuro sin luz azul, con intención
/// MILD prellenada con el signo onírico principal, prácticas vinculadas y WBTB
/// opcional con consentimiento obligatorio de cuidado del sueño.
class DreamNightRitualScreen extends ConsumerStatefulWidget {
  const DreamNightRitualScreen({
    super.key,
    this.fromWbtb = false,
    this.practiceDate,
    this.initialFocusDreamSign,
  });

  final bool fromWbtb;
  final String? practiceDate;
  final String? initialFocusDreamSign;

  @override
  ConsumerState<DreamNightRitualScreen> createState() =>
      _DreamNightRitualScreenState();
}

class _DreamNightRitualScreenState
    extends ConsumerState<DreamNightRitualScreen> {
  late final TextEditingController _mildSignController;

  bool _hydratedSession = false;
  bool _hydratedSuggestedMild = false;
  bool _usingSuggestedMild = false;

  final Set<String> _completedSteps = <String>{};
  bool _mildAffirmationSet = false;
  bool _dedicationCompleted = false;
  bool _wbtbPlanned = false;
  int _wbtbMutationSeq = 0;

  String? _activeTimerStepId;
  int _activeTimerRemaining = 0;
  Timer? _stepTimer;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _mildSignController = TextEditingController(
      text: widget.initialFocusDreamSign?.trim() ?? '',
    );
    if (widget.fromWbtb) {
      // DY-05: al abrir el ritual desde el aviso WBTB, la alarma de una sola
      // noche queda consumida de inmediato y nunca se rearma desde aquí.
      unawaited(ref.read(dreamYogaNotificationsServiceProvider).cancelWbtb());
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _mildSignController.dispose();
    super.dispose();
  }

  void _hydrateFromSession(DreamYogaNightSession? session) {
    if (_hydratedSession || session == null) return;
    _hydratedSession = true;
    _completedSteps
      ..clear()
      ..addAll(session.stepsCompleted);
    _mildAffirmationSet = session.mildAffirmationSet;
    _dedicationCompleted = session.dedicationCompleted;
    _wbtbPlanned = widget.fromWbtb ? false : session.wbtbPlanned;
    if (_mildSignController.text.trim().isEmpty &&
        session.focusDreamSignLabel != null &&
        session.focusDreamSignLabel!.trim().isNotEmpty) {
      _mildSignController.text = session.focusDreamSignLabel!.trim();
    }
  }

  void _hydrateSuggestedMild(DreamYogaPatternsSummary? patterns) {
    if (_hydratedSuggestedMild || patterns == null) return;
    _hydratedSuggestedMild = true;
    if (_mildSignController.text.trim().isNotEmpty) return;
    final candidate =
        patterns.suggestedMildSign?.label ??
        (patterns.topDreamSigns.isNotEmpty
            ? patterns.topDreamSigns.first.label
            : null);
    if (candidate != null && candidate.trim().isNotEmpty) {
      _mildSignController.text = candidate.trim();
      _usingSuggestedMild = true;
    }
  }

  void _toggleStepTimer(String stepId, int durationSeconds) {
    if (_activeTimerStepId == stepId && _activeTimerRemaining > 0) {
      _stepTimer?.cancel();
      setState(() {
        _activeTimerStepId = null;
        _activeTimerRemaining = 0;
      });
      return;
    }

    _stepTimer?.cancel();
    setState(() {
      _activeTimerStepId = stepId;
      _activeTimerRemaining = durationSeconds;
    });
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_activeTimerRemaining <= 1) {
        timer.cancel();
        setState(() {
          _activeTimerStepId = null;
          _activeTimerRemaining = 0;
          _completedSteps.add(stepId);
        });
      } else {
        setState(() => _activeTimerRemaining--);
      }
    });
  }

  Future<void> _handleWbtbToggle({
    required bool nextValue,
    required DreamYogaConfig config,
    required DreamYogaUserSettings? settings,
    required bool useUltraDark,
  }) async {
    _wbtbMutationSeq++;
    if (!nextValue) {
      setState(() => _wbtbPlanned = false);
      // Cancela de inmediato el recordatorio 7432 al apagar WBTB esta noche
      // e invalida cualquier programación pendiente del guardado en vuelo.
      await ref.read(dreamYogaNotificationsServiceProvider).cancelWbtb();
      return;
    }

    final needsConsent =
        settings == null ||
        !settings.wbtbOptIn ||
        settings.wbtbSafetyAcknowledgedAt == null;

    if (needsConsent) {
      final accepted = await showDreamYogaWbtbConsentDialog(
        context,
        safetyNotice: config.wbtbSafetyNotice,
        ultraDark: useUltraDark,
      );
      if (!accepted || !mounted) return;

      final nowUtc = ref.read(dreamYogaClockProvider)().toUtc();
      try {
        await ref
            .read(dreamYogaSettingsProvider.notifier)
            .updateSettings(
              UpdateDreamYogaUserSettingsInput(
                wbtbOptIn: true,
                wbtbSafetyAcknowledgedAt:
                    settings?.wbtbSafetyAcknowledgedAt ?? nowUtc,
              ),
            );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.dreamYogaSaveError)),
          );
        }
        return;
      }
    }

    if (mounted) {
      setState(() => _wbtbPlanned = true);
    }
  }

  Future<void> _saveRitual({
    required String effectiveDate,
    required DreamYogaConfig config,
    required DreamYogaUserSettings? settings,
  }) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final guard = ref.read(dreamYogaSessionGuardProvider);
    if (guard.isAwaitingMeConfirmation) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSessionSyncing)),
      );
      return;
    }

    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    final startWbtbSeq = _wbtbMutationSeq;

    setState(() => _saving = true);
    try {
      final focusLabel = _mildSignController.text.trim();
      final latestSettings =
          ref.read(dreamYogaSettingsProvider).value ?? settings;
      final canPlanWbtb =
          !widget.fromWbtb &&
          config.wbtbEnabled &&
          _wbtbPlanned &&
          latestSettings != null &&
          latestSettings.wbtbOptIn &&
          latestSettings.wbtbSafetyAcknowledgedAt != null;

      final saved = await ref
          .read(dreamYogaNightSessionProvider(effectiveDate).notifier)
          .upsertSession(
            UpsertDreamYogaNightSessionInput(
              stepsCompleted: _completedSteps.toList(),
              focusDreamSignLabel: focusLabel.isEmpty ? null : focusLabel,
              clearFocusDreamSignLabel: focusLabel.isEmpty,
              mildAffirmationSet: _mildAffirmationSet,
              dedicationCompleted: _dedicationCompleted,
              wbtbPlanned: canPlanWbtb,
              completedAt: _completedSteps.isNotEmpty
                  ? ref.read(dreamYogaClockProvider)().toUtc()
                  : null,
            ),
          );

      final stillSameSession =
          !guard.isAwaitingMeConfirmation &&
          guard.confirmedAccountId == startAccountId &&
          guard.currentAuthEpoch == startEpoch &&
          guard.sessionGeneration == startGen;
      final wbtbStillArmed =
          mounted && _wbtbPlanned && startWbtbSeq == _wbtbMutationSeq;
      final notifications = ref.read(dreamYogaNotificationsServiceProvider);
      var armedWbtb = false;
      if (stillSameSession &&
          wbtbStillArmed &&
          !widget.fromWbtb &&
          saved.wbtbPlanned &&
          latestSettings != null) {
        final brand = ref.read(dreamYogaBrandKeyProvider);
        if (startAccountId.isNotEmpty) {
          armedWbtb = await notifications.scheduleTonightWbtb(
            config: config,
            settings: latestSettings,
            nightSession: saved,
            accountId: startAccountId,
            brand: brand,
            practiceDate: effectiveDate,
          );
        }
      } else if (stillSameSession || widget.fromWbtb || !wbtbStillArmed) {
        await notifications.cancelWbtb();
      }

      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            armedWbtb
                ? l10n.dreamYogaNightSavedWbtbArmed
                : l10n.dreamYogaNightSaved,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final effectiveDate =
        widget.practiceDate ??
        dreamYogaFormatLocalDate(ref.watch(dreamYogaClockProvider)());

    final configAsync = ref.watch(dreamYogaConfigProvider);
    final settingsAsync = ref.watch(dreamYogaSettingsProvider);
    final sessionAsync = ref.watch(
      dreamYogaNightSessionProvider(effectiveDate),
    );
    final patternsAsync = ref.watch(dreamYogaPatternsProvider(30));
    final guard = ref.watch(dreamYogaSessionGuardProvider);

    final settings = settingsAsync.value;
    final useUltraDark = settings?.ultraDarkAmberMode ?? true;

    _hydrateFromSession(sessionAsync.value);
    _hydrateSuggestedMild(patternsAsync.value);

    final screen = Builder(
      builder: (themedContext) {
        final theme = Theme.of(themedContext);
        final delayMinutes = (settings?.wbtbDelayMinutes ?? 300).clamp(
          270,
          390,
        );
        final delayHours = delayMinutes ~/ 60;
        final delayRemainder = delayMinutes % 60;

        return Scaffold(
          key: const ValueKey('dream_night_ritual_screen'),
          appBar: AppBar(title: Text(l10n.dreamYogaNightScreenTitle)),
          body: AdaptivePageBody(
            maxWidth: 760,
            child: configAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(padding24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.dreamYogaLoadError,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: padding12),
                      OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(dreamYogaConfigProvider),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              ),
              data: (config) {
                final steps = [...config.nightRitualSteps]
                  ..sort((a, b) => a.order.compareTo(b.order));
                final linkedAudios = config.linkedContent.audios;
                final linkedTexts = config.linkedContent.texts;

                return ListView(
                  key: const ValueKey('dream_night_ritual_list'),
                  padding: const EdgeInsets.fromLTRB(
                    padding16,
                    padding12,
                    padding16,
                    32,
                  ),
                  children: [
                    if (widget.fromWbtb) ...[
                      Card(
                        key: const ValueKey('dream_night_wbtb_banner'),
                        margin: const EdgeInsets.only(bottom: padding16),
                        child: Padding(
                          padding: const EdgeInsets.all(padding14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.nights_stay_outlined),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.dreamYogaNightWbtbBanner,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Pasos del ritual nocturno configurados por la marca.
                    for (final step in steps) ...[
                      _NightRitualStepCard(
                        key: ValueKey('dream_night_step_${step.id}'),
                        step: step,
                        completed: _completedSteps.contains(step.id),
                        timerRemaining: _activeTimerStepId == step.id
                            ? _activeTimerRemaining
                            : 0,
                        onToggleCompleted: (checked) {
                          setState(() {
                            if (checked) {
                              _completedSteps.add(step.id);
                            } else {
                              _completedSteps.remove(step.id);
                            }
                          });
                        },
                        onToggleTimer: step.optionalDurationSeconds != null
                            ? () => _toggleStepTimer(
                                step.id,
                                step.optionalDurationSeconds!,
                              )
                            : null,
                        extraBody: _buildStepExtraBody(
                          themedContext,
                          step: step,
                        ),
                      ),
                      const SizedBox(height: padding12),
                    ],

                    // Prácticas nocturnas vinculadas (audios y textos).
                    if (linkedAudios.isNotEmpty || linkedTexts.isNotEmpty) ...[
                      const SizedBox(height: padding8),
                      Text(
                        l10n.dreamYogaLinkedContentTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final audio in linkedAudios)
                        Card(
                          margin: const EdgeInsets.only(bottom: padding8),
                          child: ListTile(
                            key: ValueKey('dream_night_audio_${audio.id}'),
                            leading: const Icon(Icons.headphones_outlined),
                            title: Text(audio.title),
                            subtitle: audio.subtitle != null
                                ? Text(audio.subtitle!)
                                : null,
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(themedContext).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TrackView(trackId: audio.id),
                              ),
                            ),
                          ),
                        ),
                      for (final textItem in linkedTexts)
                        Card(
                          margin: const EdgeInsets.only(bottom: padding8),
                          child: ListTile(
                            key: ValueKey('dream_night_text_${textItem.id}'),
                            leading: const Icon(Icons.menu_book_outlined),
                            title: Text(textItem.title),
                            subtitle: textItem.subtitle != null
                                ? Text(textItem.subtitle!)
                                : null,
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(themedContext).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TextReaderView(
                                  textId: textItem.id,
                                  title: textItem.title,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],

                    // Interruptor WBTB solo para esta noche (si la marca lo habilita
                    // y no estamos ya dentro de la sesión abierta tras despertar WBTB).
                    if (config.wbtbEnabled && !widget.fromWbtb) ...[
                      const SizedBox(height: padding12),
                      Card(
                        margin: EdgeInsets.zero,
                        child: SwitchListTile(
                          key: const ValueKey('dream_night_wbtb_switch'),
                          title: Text(l10n.dreamYogaNightWbtbToggleTitle),
                          subtitle: Text(
                            l10n.dreamYogaNightWbtbToggleSubtitle(
                              delayHours,
                              delayRemainder,
                            ),
                          ),
                          value: _wbtbPlanned,
                          onChanged: (next) => _handleWbtbToggle(
                            nextValue: next,
                            config: config,
                            settings: settings,
                            useUltraDark: useUltraDark,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: padding20),
                    FilledButton(
                      key: const ValueKey('dream_night_save_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      onPressed: _saving || guard.isAwaitingMeConfirmation
                          ? null
                          : () => _saveRitual(
                              effectiveDate: effectiveDate,
                              config: config,
                              settings: settings,
                            ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.dreamYogaNightSaveCta),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    if (useUltraDark) {
      return Theme(data: dreamYogaUltraDarkTheme(context), child: screen);
    }
    return screen;
  }

  Widget? _buildStepExtraBody(
    BuildContext context, {
    required DreamNightRitualStep step,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    switch (step.kind) {
      case DreamNightRitualStepKind.mildIntention:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: padding12),
            TextField(
              key: const ValueKey('dream_night_mild_sign_field'),
              controller: _mildSignController,
              decoration: InputDecoration(
                labelText: l10n.dreamYogaNightMildFocusLabel,
                hintText: l10n.dreamYogaNightMildFocusHint,
                helperText: _usingSuggestedMild
                    ? l10n.dreamYogaNightMildSuggestedHint
                    : null,
              ),
              onChanged: (_) {
                if (_usingSuggestedMild) {
                  setState(() => _usingSuggestedMild = false);
                }
              },
            ),
            const SizedBox(height: padding8),
            CheckboxListTile(
              key: const ValueKey('dream_night_mild_affirmation_toggle'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                l10n.dreamYogaNightMildAffirmationToggle,
                style: theme.textTheme.bodyMedium,
              ),
              value: _mildAffirmationSet,
              onChanged: (v) {
                setState(() {
                  _mildAffirmationSet = v ?? false;
                  if (_mildAffirmationSet) {
                    _completedSteps.add(step.id);
                  }
                });
              },
            ),
          ],
        );
      case DreamNightRitualStepKind.dedication:
        return Padding(
          padding: const EdgeInsets.only(top: padding8),
          child: CheckboxListTile(
            key: const ValueKey('dream_night_dedication_toggle'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              l10n.dreamYogaNightDedicationToggle,
              style: theme.textTheme.bodyMedium,
            ),
            value: _dedicationCompleted,
            onChanged: (v) {
              setState(() {
                _dedicationCompleted = v ?? false;
                if (_dedicationCompleted) {
                  _completedSteps.add(step.id);
                }
              });
            },
          ),
        );
      case DreamNightRitualStepKind.posture:
      case DreamNightRitualStepKind.visualization:
      case DreamNightRitualStepKind.custom:
        return null;
    }
  }
}

class _NightRitualStepCard extends StatelessWidget {
  const _NightRitualStepCard({
    super.key,
    required this.step,
    required this.completed,
    required this.timerRemaining,
    required this.onToggleCompleted,
    this.onToggleTimer,
    this.extraBody,
  });

  final DreamNightRitualStep step;
  final bool completed;
  final int timerRemaining;
  final ValueChanged<bool> onToggleCompleted;
  final VoidCallback? onToggleTimer;
  final Widget? extraBody;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(padding16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  key: ValueKey('dream_night_step_check_${step.id}'),
                  value: completed,
                  onChanged: (v) => onToggleCompleted(v ?? false),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${step.order}. ${step.title}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        step.body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (step.optionalDurationSeconds != null &&
                onToggleTimer != null) ...[
              const SizedBox(height: padding12),
              OutlinedButton.icon(
                key: ValueKey('dream_night_step_timer_${step.id}'),
                onPressed: onToggleTimer,
                icon: Icon(
                  timerRemaining > 0
                      ? Icons.stop_circle_outlined
                      : Icons.timer_outlined,
                ),
                label: Text(
                  timerRemaining > 0
                      ? '${l10n.dreamYogaNightStepTimerRunning(timerRemaining)} · ${l10n.dreamYogaNightStepTimerStop}'
                      : l10n.dreamYogaNightStepTimerStart(
                          step.optionalDurationSeconds!,
                        ),
                ),
              ),
            ],
            ?extraBody,
          ],
        ),
      ),
    );
  }
}
