import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Ajustes personales de Yoga de los Sueños: recordatorios diurnos, horario de
/// mañana/noche, modo ultra-oscuro, modo de captura y opt-in opcional de WBTB.
class DreamYogaSettingsScreen extends ConsumerStatefulWidget {
  const DreamYogaSettingsScreen({super.key});

  @override
  ConsumerState<DreamYogaSettingsScreen> createState() =>
      _DreamYogaSettingsScreenState();
}

class _DreamYogaSettingsScreenState
    extends ConsumerState<DreamYogaSettingsScreen> {
  bool _hydrated = false;
  bool _saving = false;

  bool _daytimeCuesEnabled = true;
  int _daytimeCuesPerDay = 4;
  int _startHour = 9;
  int _endHour = 21;
  String? _morningReminderTime;
  String? _nightReminderTime;
  bool _ultraDarkAmberMode = true;
  DreamCaptureMode _preferredCaptureMode = DreamCaptureMode.text;
  bool _wbtbOptIn = false;
  int _wbtbDelayMinutes = 300;
  DateTime? _wbtbSafetyAcknowledgedAt;
  String _timezone = 'America/Mexico_City';

  void _hydrateFrom(DreamYogaUserSettings settings) {
    if (_hydrated) return;
    _hydrated = true;
    _daytimeCuesEnabled = settings.daytimeCuesEnabled;
    _daytimeCuesPerDay = settings.daytimeCuesPerDay.clamp(1, 8);
    _startHour = settings.daytimeWindowStartHour.clamp(0, 22);
    _endHour = settings.daytimeWindowEndHour.clamp(_startHour + 1, 23);
    _morningReminderTime = settings.morningReminderTime;
    _nightReminderTime = settings.nightReminderTime;
    _ultraDarkAmberMode = settings.ultraDarkAmberMode;
    _preferredCaptureMode = settings.preferredCaptureMode;
    _wbtbOptIn = settings.wbtbOptIn;
    _wbtbDelayMinutes = settings.wbtbDelayMinutes.clamp(270, 390);
    _wbtbSafetyAcknowledgedAt = settings.wbtbSafetyAcknowledgedAt;
    _timezone = settings.timezone;
  }

  static String _formatHour(int hour) =>
      '${hour.toString().padLeft(2, '0')}:00';

  static String _formatHhMm(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  static TimeOfDay _parseTimeOrDefault(String? raw, TimeOfDay fallback) {
    if (raw == null || !raw.contains(':')) return fallback;
    final parts = raw.split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  Future<void> _pickMorningTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTimeOrDefault(
        _morningReminderTime,
        const TimeOfDay(hour: 7, minute: 30),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _morningReminderTime = _formatHhMm(picked));
    }
  }

  Future<void> _pickNightTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTimeOrDefault(
        _nightReminderTime,
        const TimeOfDay(hour: 22, minute: 0),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _nightReminderTime = _formatHhMm(picked));
    }
  }

  Future<void> _handleWbtbToggle(
    bool nextValue,
    DreamYogaConfig config,
  ) async {
    if (!nextValue) {
      setState(() => _wbtbOptIn = false);
      // Cancela de inmediato el recordatorio local 7432 al desactivar opt-in.
      await ref.read(dreamYogaNotificationsServiceProvider).cancelWbtb();
      return;
    }

    if (_wbtbSafetyAcknowledgedAt == null) {
      final accepted = await showDreamYogaWbtbConsentDialog(
        context,
        safetyNotice: config.wbtbSafetyNotice,
      );
      if (!accepted || !mounted) return;
      final nowUtc = ref.read(dreamYogaClockProvider)().toUtc();
      setState(() {
        _wbtbSafetyAcknowledgedAt = nowUtc;
        _wbtbOptIn = true;
      });
      return;
    }

    setState(() => _wbtbOptIn = true);
  }

  Future<void> _save(DreamYogaConfig? config) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    if (_endHour <= _startHour) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSettingsWindowError)),
      );
      return;
    }

    final guard = ref.read(dreamYogaSessionGuardProvider);
    if (guard.isAwaitingMeConfirmation) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSessionSyncing)),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final effectiveWbtbOptIn =
          (config?.wbtbEnabled ?? false) &&
          _wbtbOptIn &&
          _wbtbSafetyAcknowledgedAt != null;
      final input = UpdateDreamYogaUserSettingsInput(
        daytimeCuesEnabled: _daytimeCuesEnabled,
        daytimeCuesPerDay: _daytimeCuesPerDay,
        daytimeWindowStartHour: _startHour,
        daytimeWindowEndHour: _endHour,
        morningReminderTime: _morningReminderTime,
        clearMorningReminderTime: _morningReminderTime == null,
        nightReminderTime: _nightReminderTime,
        clearNightReminderTime: _nightReminderTime == null,
        wbtbOptIn: effectiveWbtbOptIn,
        wbtbDelayMinutes: _wbtbDelayMinutes,
        wbtbSafetyAcknowledgedAt: _wbtbSafetyAcknowledgedAt,
        ultraDarkAmberMode: _ultraDarkAmberMode,
        preferredCaptureMode: _preferredCaptureMode,
        timezone: _timezone,
      );

      final updated = await ref
          .read(dreamYogaSettingsProvider.notifier)
          .updateSettings(input);

      if (!updated.wbtbOptIn || updated.wbtbSafetyAcknowledgedAt == null) {
        await ref.read(dreamYogaNotificationsServiceProvider).cancelWbtb();
      }
      if (config != null) {
        final accountId = guard.confirmedAccountId;
        final brand = ref.read(dreamYogaBrandKeyProvider);
        if (accountId.isNotEmpty) {
          await ref
              .read(dreamYogaNotificationsServiceProvider)
              .syncSlidingWindow(
                config: config,
                settings: updated,
                accountId: accountId,
                brand: brand,
                force: true,
              );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSettingsSaved)),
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
    final theme = Theme.of(context);
    final settingsAsync = ref.watch(dreamYogaSettingsProvider);
    final configAsync = ref.watch(dreamYogaConfigProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);

    final loadedSettings = settingsAsync.value;
    if (loadedSettings != null) {
      _hydrateFrom(loadedSettings);
    }
    final config = configAsync.value;

    final delayHours = _wbtbDelayMinutes ~/ 60;
    final delayMinutes = _wbtbDelayMinutes % 60;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.dreamYogaSettingsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.dreamYogaLoadError, textAlign: TextAlign.center),
                  const SizedBox(height: padding12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => ref.invalidate(dreamYogaSettingsProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (_) {
            return ListView(
              key: const ValueKey('dream_yoga_settings_list'),
              padding: const EdgeInsets.fromLTRB(
                padding16,
                padding12,
                padding16,
                32,
              ),
              children: [
                _SectionTitle(l10n.dreamYogaSettingsDaytimeSection),
                _SettingsCard(
                  children: [
                    SwitchListTile(
                      key: const ValueKey('dream_settings_daytime_switch'),
                      title: Text(l10n.dreamYogaSettingsDaytimeEnabled),
                      value: _daytimeCuesEnabled,
                      onChanged: (v) => setState(() => _daytimeCuesEnabled = v),
                    ),
                    if (_daytimeCuesEnabled) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          padding16,
                          padding12,
                          padding16,
                          padding8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.dreamYogaSettingsFrequency(
                                _daytimeCuesPerDay,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Slider(
                              key: const ValueKey(
                                'dream_settings_frequency_slider',
                              ),
                              min: 1,
                              max: 8,
                              divisions: 7,
                              value: _daytimeCuesPerDay.toDouble(),
                              label: '$_daytimeCuesPerDay',
                              onChanged: (v) => setState(
                                () => _daytimeCuesPerDay = v.round(),
                              ),
                            ),
                            const SizedBox(height: padding8),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    key: const ValueKey(
                                      'dream_settings_start_hour',
                                    ),
                                    initialValue: _startHour,
                                    decoration: InputDecoration(
                                      labelText: l10n.dreamYogaSettingsStartHour,
                                    ),
                                    items: [
                                      for (var h = 5; h <= 22; h++)
                                        DropdownMenuItem(
                                          value: h,
                                          child: Text(_formatHour(h)),
                                        ),
                                    ],
                                    onChanged: (value) {
                                      if (value == null) return;
                                      setState(() {
                                        _startHour = value;
                                        if (_endHour <= _startHour) {
                                          _endHour = (_startHour + 1).clamp(
                                            1,
                                            23,
                                          );
                                        }
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: padding12),
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    key: const ValueKey(
                                      'dream_settings_end_hour',
                                    ),
                                    initialValue: _endHour,
                                    decoration: InputDecoration(
                                      labelText: l10n.dreamYogaSettingsEndHour,
                                    ),
                                    items: [
                                      for (var h = _startHour + 1; h <= 23; h++)
                                        DropdownMenuItem(
                                          value: h,
                                          child: Text(_formatHour(h)),
                                        ),
                                    ],
                                    onChanged: (value) {
                                      if (value == null) return;
                                      setState(() => _endHour = value);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: padding16),
                _SectionTitle(l10n.dreamYogaSettingsDailyRemindersSection),
                _SettingsCard(
                  children: [
                    ListTile(
                      key: const ValueKey('dream_settings_morning_time'),
                      title: Text(l10n.dreamYogaSettingsMorningReminder),
                      subtitle: Text(
                        _morningReminderTime ?? l10n.dreamYogaSettingsNotSet,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_morningReminderTime != null)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _morningReminderTime = null),
                              child: Text(l10n.dreamYogaSettingsClearTime),
                            ),
                          const Icon(Icons.schedule_outlined),
                        ],
                      ),
                      onTap: _pickMorningTime,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('dream_settings_night_time'),
                      title: Text(l10n.dreamYogaSettingsNightReminder),
                      subtitle: Text(
                        _nightReminderTime ?? l10n.dreamYogaSettingsNotSet,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_nightReminderTime != null)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _nightReminderTime = null),
                              child: Text(l10n.dreamYogaSettingsClearTime),
                            ),
                          const Icon(Icons.nights_stay_outlined),
                        ],
                      ),
                      onTap: _pickNightTime,
                    ),
                  ],
                ),
                const SizedBox(height: padding16),
                _SectionTitle(l10n.dreamYogaSettingsExperienceSection),
                _SettingsCard(
                  children: [
                    SwitchListTile(
                      key: const ValueKey('dream_settings_ultradark_switch'),
                      title: Text(l10n.dreamYogaSettingsUltraDarkTitle),
                      subtitle: Text(l10n.dreamYogaSettingsUltraDarkSubtitle),
                      value: _ultraDarkAmberMode,
                      onChanged: (v) => setState(() => _ultraDarkAmberMode = v),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(padding16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.dreamYogaSettingsPreferredCapture,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: padding8,
                            runSpacing: padding8,
                            children: [
                              for (final mode in DreamCaptureMode.values)
                                ChoiceChip(
                                  key: ValueKey(
                                    'dream_settings_capture_${mode.wire}',
                                  ),
                                  label: Text(
                                    dreamCaptureModeLabel(l10n, mode),
                                  ),
                                  selected: _preferredCaptureMode == mode,
                                  onSelected: (_) => setState(
                                    () => _preferredCaptureMode = mode,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (config?.wbtbEnabled == true) ...[
                  const SizedBox(height: padding16),
                  _SectionTitle(l10n.dreamYogaSettingsWbtbSection),
                  _SettingsCard(
                    children: [
                      SwitchListTile(
                        key: const ValueKey('dream_settings_wbtb_switch'),
                        title: Text(l10n.dreamYogaSettingsWbtbOptIn),
                        subtitle: Text(l10n.dreamYogaSettingsWbtbOptInSubtitle),
                        value: _wbtbOptIn,
                        onChanged: (value) => _handleWbtbToggle(value, config!),
                      ),
                      if (_wbtbOptIn) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            padding16,
                            padding12,
                            padding16,
                            padding8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.dreamYogaSettingsWbtbDelay(
                                  delayHours,
                                  delayMinutes,
                                ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Slider(
                                key: const ValueKey(
                                  'dream_settings_wbtb_delay_slider',
                                ),
                                min: 270,
                                max: 390,
                                divisions: 8,
                                value: _wbtbDelayMinutes.toDouble(),
                                onChanged: (v) => setState(
                                  () => _wbtbDelayMinutes = v.round(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: padding24),
                FilledButton(
                  key: const ValueKey('dream_settings_save_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  onPressed: _saving || guard.isAwaitingMeConfirmation
                      ? null
                      : () => _save(config),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.dreamYogaSettingsSaveCta),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: padding8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.2),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}
