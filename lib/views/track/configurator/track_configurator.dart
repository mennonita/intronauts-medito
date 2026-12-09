import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/background_sounds/background_sounds_notifier.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/meditation/track_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/background_sounds/background_sounds_repository.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/views/player/player_view.dart';
import 'package:medito/views/subscription/paywall_screen.dart';

import 'modular_parts_sheet.dart';
import 'pause_math.dart';

class TrackConfigurator extends ConsumerStatefulWidget {
  const TrackConfigurator({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<TrackConfigurator> createState() => _TrackConfiguratorState();
}

class _TrackConfiguratorState extends ConsumerState<TrackConfigurator> {
  late List<SelectedPartChoice> _choices;
  late List<({TrackPart part, SelectedPartChoice choice})> _activeEntries;
  late List<String> _partIds;
  late List<int> _weights;
  late List<PauseGapSpec> _specs;
  late List<int> _pauses;
  late int _voiceTotalMs;
  late int _minPauseTotal;
  late int _budget;
  late bool _isWeightedMode;

  List<TrackPreset> _presets = const <TrackPreset>[];
  bool _rememberLastChoice = true;
  bool _userModified = false;
  bool _serverRejectedEntitlement = false;
  int _presetLoadEpoch = 0;
  String? _activeUserId;

  BackgroundSoundsModel? _backgroundSound;
  Object? _startToken;

  bool get _starting => _startToken != null;
  bool get _canCustomize =>
      widget.track.modularEntitled && !_serverRejectedEntitlement;
  bool get _supportsTrailingPause {
    final parts = widget.track.parts;
    if (parts == null || parts.isEmpty) return false;
    return widget.track.hasModularOptions ||
        parts.any(
          (part) =>
              part.sectionGroup != null ||
              part.optional ||
              !part.defaultEnabled ||
              part.minPauseAfterMs > 0 ||
              !part.allowExtraSilence ||
              part.silenceWeight != 1.0 ||
              part.variants.isNotEmpty,
        );
  }

  String get _accountScope {
    final meId = ref.read(meProvider).value?.id;
    if (meId != null && meId.isNotEmpty) return meId;
    final prefs = ref.read(sharedPreferencesProvider);
    final serverId = prefs.getString(SharedPreferenceConstants.serverUserId);
    if (serverId != null && serverId.isNotEmpty) return serverId;
    final localId = prefs.getString(SharedPreferenceConstants.userId);
    if (localId != null && localId.isNotEmpty) return localId;
    return 'anon';
  }

  String get _preferenceKey =>
      '${SharedPreferenceConstants.trackPartPausesPrefix}${_accountScope}_${widget.track.id}';

  @override
  void initState() {
    super.initState();
    _activeUserId = ref.read(meProvider).value?.id;
    _loadConfiguration();
    final savedSound = ref
        .read(backgroundSoundsRepositoryProvider)
        .getSelectedBgSoundFromSharedPreferences();
    _backgroundSound = savedSound?.id == kNoneBackgroundSoundId
        ? null
        : savedSound;
    _loadPresetsIfModular();
  }

  @override
  void didUpdateWidget(TrackConfigurator oldWidget) {
    super.didUpdateWidget(oldWidget);
    final track = widget.track;
    if (track.id != oldWidget.track.id ||
        track.partsRevision != oldWidget.track.partsRevision ||
        track.modularEntitled != oldWidget.track.modularEntitled ||
        !listEquals(track.parts, oldWidget.track.parts)) {
      _presetLoadEpoch++;
      _startToken = null;
      _userModified = false;
      _serverRejectedEntitlement = false;
      _presets = const <TrackPreset>[];
      _loadConfiguration();
      _loadPresetsIfModular();
    }
  }

  @override
  void dispose() {
    _startToken = null;
    super.dispose();
  }

  List<SelectedPartChoice> _defaultChoicesFor(List<TrackPart> parts) {
    final choices = <SelectedPartChoice>[
      for (final part in parts)
        SelectedPartChoice(
          partId: part.id,
          enabled: !part.optional || part.defaultEnabled,
        ),
    ];
    if (!choices.any((choice) => choice.enabled) && choices.isNotEmpty) {
      choices[0] = choices[0].copyWith(enabled: true);
    }
    return choices;
  }

  void _loadConfiguration({bool restoreLegacyPauses = true}) {
    final parts = widget.track.parts!;
    _choices = _defaultChoicesFor(parts);
    _recomputeDerivedState(
      restoreLegacyPauses:
          restoreLegacyPauses &&
          _canCustomize &&
          !widget.track.hasModularOptions,
    );
  }

  List<({TrackPart part, SelectedPartChoice choice})> _gapEntriesFor(
    List<({TrackPart part, SelectedPartChoice choice})> active,
  ) {
    if (active.isEmpty) {
      return const <({TrackPart part, SelectedPartChoice choice})>[];
    }
    if (_supportsTrailingPause) return active;
    return active.length <= 1
        ? const <({TrackPart part, SelectedPartChoice choice})>[]
        : active.sublist(0, active.length - 1);
  }

  List<int> _serializePausesMs(List<int> pausesSeconds) {
    if (pausesSeconds.isEmpty) return const <int>[];
    if (_supportsTrailingPause && pausesSeconds.last == 0) {
      return [
        for (var i = 0; i < pausesSeconds.length - 1; i++)
          pausesSeconds[i] * 1000,
      ];
    }
    return [for (final pause in pausesSeconds) pause * 1000];
  }

  List<int>? _preferredPausesFromPreset(
    TrackPreset preset,
    List<SelectedPartChoice> choices,
  ) {
    final activeCount = choices.where((choice) => choice.enabled).length;
    final expectedCount = _supportsTrailingPause
        ? activeCount
        : math.max(0, activeCount - 1);
    if (preset.pausesMs.length == expectedCount) {
      return [for (final ms in preset.pausesMs) ms ~/ 1000];
    }
    if (_supportsTrailingPause &&
        activeCount > 0 &&
        preset.pausesMs.length == activeCount - 1) {
      return [for (final ms in preset.pausesMs) ms ~/ 1000, 0];
    }
    return null;
  }

  void _recomputeDerivedState({
    bool restoreLegacyPauses = false,
    List<int>? preferredPausesSeconds,
  }) {
    final parts = widget.track.parts!;
    final byId = {for (final choice in _choices) choice.partId: choice};
    final activeEntries = <({TrackPart part, SelectedPartChoice choice})>[
      for (final part in parts)
        if ((byId[part.id]?.enabled ?? (!part.optional || part.defaultEnabled)))
          (
            part: part,
            choice: byId[part.id] ?? SelectedPartChoice(partId: part.id),
          ),
    ];
    if (activeEntries.isEmpty && parts.isNotEmpty) {
      activeEntries.add((
        part: parts.first,
        choice: SelectedPartChoice(partId: parts.first.id),
      ));
    }

    _activeEntries = activeEntries;
    _partIds = [for (final entry in activeEntries) entry.part.id];
    final gapEntries = _gapEntriesFor(activeEntries);

    _specs = [
      for (final entry in gapEntries)
        PauseGapSpec(
          minPauseSeconds: (entry.part.minPauseAfterMs + 999) ~/ 1000,
          allowExtraSilence: entry.part.allowExtraSilence,
          silenceWeight: entry.part.silenceWeight,
          defaultPauseSeconds:
              entry.part.effectiveDefaultPauseAfterMs(entry.choice.variantId) ~/
              1000,
        ),
    ];
    _weights = [for (final spec in _specs) spec.defaultPauseSeconds];
    _isWeightedMode = _specs.any((spec) => !spec.isLegacyDefault);
    _voiceTotalMs = activeEntries.fold(
      0,
      (sum, entry) =>
          sum + entry.part.effectiveDurationMs(entry.choice.variantId),
    );
    _minPauseTotal = minPauseTotal(_specs);
    _budget = _isWeightedMode
        ? maxPauseBudgetForSpecs(_specs, _voiceTotalMs)
        : pauseBudget(_weights.length, _voiceTotalMs);

    final defaultPauses = _defaultPausesForSpecs(_specs);
    final candidatePauses =
        preferredPausesSeconds ??
        (restoreLegacyPauses ? _restorePauses() : null) ??
        defaultPauses;
    _pauses = _clampPausesForCurrentMode(candidatePauses);
  }

  List<int> _defaultPausesForSpecs(List<PauseGapSpec> specs) => [
    for (final spec in specs)
      spec.allowExtraSilence
          ? math.max(spec.clampedMinSeconds, spec.defaultPauseSeconds)
          : spec.clampedMinSeconds,
  ];

  List<int> _clampPausesForCurrentMode(List<int> pauses) => _isWeightedMode
      ? clampWeightedPauses(pauses, _specs, _budget)
      : clampPauses(pauses, _budget);

  Future<void> _loadPresetsIfModular() async {
    if (!widget.track.hasModularOptions || !_canCustomize) return;
    final epoch = ++_presetLoadEpoch;
    final trackId = widget.track.id;
    final userId = ref.read(meProvider).value?.id;
    try {
      final loaded = await ref
          .read(trackRepositoryProvider)
          .listTrackPresets(trackId);
      if (!mounted ||
          epoch != _presetLoadEpoch ||
          widget.track.id != trackId ||
          (userId != null && ref.read(meProvider).value?.id != userId)) {
        return;
      }
      TrackPreset? lastUsed;
      for (final preset in loaded) {
        if (preset.isLastUsed) {
          lastUsed = preset;
          break;
        }
      }
      setState(() {
        _presets = loaded;
        if (lastUsed != null && !_userModified && _canCustomize) {
          _applyPresetSelection(lastUsed);
        }
      });
    } catch (_) {
      // Si falla la carga de configuraciones guardadas, conserva el estado base.
    }
  }

  void _applyPresetSelection(TrackPreset preset) {
    final parts = widget.track.parts!;
    final byId = {
      for (final choice in preset.selectedParts) choice.partId: choice,
    };
    final nextChoices = <SelectedPartChoice>[
      for (final part in parts) _sanitizeChoice(part, byId[part.id]),
    ];
    if (!nextChoices.any((choice) => choice.enabled) &&
        nextChoices.isNotEmpty) {
      nextChoices[0] = nextChoices[0].copyWith(enabled: true);
    }
    _choices = nextChoices;
    final preferredPauses = _preferredPausesFromPreset(preset, nextChoices);
    _recomputeDerivedState(preferredPausesSeconds: preferredPauses);
  }

  SelectedPartChoice _sanitizeChoice(TrackPart part, SelectedPartChoice? raw) {
    if (raw == null) {
      return SelectedPartChoice(
        partId: part.id,
        enabled: !part.optional || part.defaultEnabled,
      );
    }
    final enabled = !part.optional ? true : raw.enabled;
    final matchedVariant = part.variantById(raw.variantId);
    final variantId =
        matchedVariant == null ||
            (matchedVariant.kind == 'full' && matchedVariant.id == 'full')
        ? null
        : matchedVariant.id;
    return SelectedPartChoice(
      partId: part.id,
      enabled: enabled,
      variantId: variantId,
    );
  }

  List<int>? _restorePauses() {
    final prefs = ref.read(sharedPreferencesProvider);
    final saved = prefs.get(_preferenceKey);
    if (saved is! String) return null;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is! Map ||
          decoded['partIds'] is! List ||
          !listEquals(decoded['partIds'] as List, _partIds)) {
        return null;
      }
      final pauses = decoded['pausesMs'];
      if (pauses is! List ||
          pauses.length != _weights.length ||
          !pauses.every((pause) => pause is int)) {
        return null;
      }
      return [for (final pause in pauses) (pause as int) ~/ 1000];
    } on FormatException {
      return null;
    }
  }

  void _setPauses(List<int> pauses) {
    _userModified = true;
    setState(() => _pauses = pauses);
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(
            _preferenceKey,
            jsonEncode({
              'partIds': _partIds,
              'pausesMs': [for (final pause in pauses) pause * 1000],
            }),
          ),
    );
  }

  void _setTotal(double value, double minimum, double maximum) {
    final atMax = value >= maximum;
    final extraBudget = math.max(0, _budget - _minPauseTotal);
    final steps = ((value - minimum) / pauseEditStepSeconds).round().clamp(
      0,
      extraBudget ~/ pauseEditStepSeconds,
    );
    final target = atMax
        ? _budget
        : _minPauseTotal + steps * pauseEditStepSeconds;
    final distributed = _isWeightedMode
        ? distributeWeightedPauses(_specs, target, includeRemainder: atMax)
        : distributePauses(_weights, target, includeRemainder: atMax);
    _setPauses(distributed);
  }

  void _adjustPause(int index, int delta) {
    final spec = _specs[index];
    if (!spec.allowExtraSilence) return;
    final current = _pauses[index];
    final remaining = _budget - pauseTotal(_pauses);
    final limit = math.min(spec.maxSeconds, current + remaining);
    _setPauses(
      [..._pauses]
        ..[index] = (current + delta).clamp(spec.clampedMinSeconds, limit),
    );
  }

  int _estimateSecondsForChoices(List<SelectedPartChoice> choices) {
    final parts = widget.track.parts!;
    final byId = {for (final choice in choices) choice.partId: choice};
    final active = <({TrackPart part, SelectedPartChoice choice})>[
      for (final part in parts)
        if (byId[part.id]?.enabled ?? (!part.optional || part.defaultEnabled))
          (
            part: part,
            choice: byId[part.id] ?? SelectedPartChoice(partId: part.id),
          ),
    ];
    if (active.isEmpty) return 0;
    final voiceMs = active.fold(
      0,
      (sum, entry) =>
          sum + entry.part.effectiveDurationMs(entry.choice.variantId),
    );
    final sameSelection = listEquals(choices, _choices);
    if (sameSelection) {
      return (voiceMs / 1000).floor() + pauseTotal(_pauses);
    }
    final gapEntries = _gapEntriesFor(active);
    final specs = [
      for (final entry in gapEntries)
        PauseGapSpec(
          minPauseSeconds: (entry.part.minPauseAfterMs + 999) ~/ 1000,
          allowExtraSilence: entry.part.allowExtraSilence,
          silenceWeight: entry.part.silenceWeight,
          defaultPauseSeconds:
              entry.part.effectiveDefaultPauseAfterMs(entry.choice.variantId) ~/
              1000,
        ),
    ];
    final weighted = specs.any((spec) => !spec.isLegacyDefault);
    final budget = weighted
        ? maxPauseBudgetForSpecs(specs, voiceMs)
        : pauseBudget(specs.length, voiceMs);
    final defaults = _defaultPausesForSpecs(specs);
    final pauses = weighted
        ? clampWeightedPauses(defaults, specs, budget)
        : clampPauses(defaults, budget);
    return (voiceMs / 1000).floor() + pauseTotal(pauses);
  }

  List<int> _pausesMsForChoices(List<SelectedPartChoice> choices) {
    if (listEquals(choices, _choices)) {
      return _serializePausesMs(_pauses);
    }
    final parts = widget.track.parts!;
    final byId = {for (final choice in choices) choice.partId: choice};
    final active = <({TrackPart part, SelectedPartChoice choice})>[
      for (final part in parts)
        if (byId[part.id]?.enabled ?? (!part.optional || part.defaultEnabled))
          (
            part: part,
            choice: byId[part.id] ?? SelectedPartChoice(partId: part.id),
          ),
    ];
    final gapEntries = _gapEntriesFor(active);
    if (gapEntries.isEmpty) return const <int>[];
    final voiceMs = active.fold(
      0,
      (sum, entry) =>
          sum + entry.part.effectiveDurationMs(entry.choice.variantId),
    );
    final specs = [
      for (final entry in gapEntries)
        PauseGapSpec(
          minPauseSeconds: (entry.part.minPauseAfterMs + 999) ~/ 1000,
          allowExtraSilence: entry.part.allowExtraSilence,
          silenceWeight: entry.part.silenceWeight,
          defaultPauseSeconds:
              entry.part.effectiveDefaultPauseAfterMs(entry.choice.variantId) ~/
              1000,
        ),
    ];
    final weighted = specs.any((spec) => !spec.isLegacyDefault);
    final budget = weighted
        ? maxPauseBudgetForSpecs(specs, voiceMs)
        : pauseBudget(specs.length, voiceMs);
    final defaults = _defaultPausesForSpecs(specs);
    final pauses = weighted
        ? clampWeightedPauses(defaults, specs, budget)
        : clampPauses(defaults, budget);
    return _serializePausesMs(pauses);
  }

  Future<TrackPreset?> _saveNamedPreset(
    String name,
    List<SelectedPartChoice> choices,
  ) async {
    final epoch = _presetLoadEpoch;
    final userId = ref.read(meProvider).value?.id;
    final preset = TrackPreset(
      id: '',
      name: name,
      isLastUsed: false,
      selectedParts: choices,
      pausesMs: _pausesMsForChoices(choices),
    );
    try {
      final saved = await ref
          .read(trackRepositoryProvider)
          .saveTrackPreset(widget.track.id, preset);
      if (!mounted ||
          epoch != _presetLoadEpoch ||
          (userId != null && ref.read(meProvider).value?.id != userId)) {
        return null;
      }
      setState(() {
        _presets = [
          for (final item in _presets)
            if (item.id != saved.id) item,
          saved,
        ];
      });
      return saved;
    } on ApiRejectedError catch (error) {
      if (mounted &&
          epoch == _presetLoadEpoch &&
          error.code == 'modular_entitlement_required') {
        _handleEntitlementRejection();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteNamedPreset(String presetId) async {
    final epoch = _presetLoadEpoch;
    final userId = ref.read(meProvider).value?.id;
    try {
      await ref
          .read(trackRepositoryProvider)
          .deleteTrackPreset(widget.track.id, presetId);
      if (!mounted ||
          epoch != _presetLoadEpoch ||
          (userId != null && ref.read(meProvider).value?.id != userId)) {
        return;
      }
      setState(() {
        _presets = [
          for (final item in _presets)
            if (item.id != presetId) item,
        ];
      });
    } catch (_) {
      // Ignora fallos silenciosos al borrar si el usuario ya cerró la vista.
    }
  }

  Future<void> _persistLastUsedPreset() async {
    if (!widget.track.hasModularOptions ||
        !_canCustomize ||
        !_rememberLastChoice) {
      return;
    }
    final epoch = _presetLoadEpoch;
    final userId = ref.read(meProvider).value?.id;
    String existingId = '';
    for (final preset in _presets) {
      if (preset.isLastUsed) {
        existingId = preset.id;
        break;
      }
    }
    final preset = TrackPreset(
      id: existingId,
      name: 'Última elección',
      isLastUsed: true,
      selectedParts: _choices,
      pausesMs: _serializePausesMs(_pauses),
    );
    try {
      final saved = await ref
          .read(trackRepositoryProvider)
          .saveTrackPreset(widget.track.id, preset);
      if (!mounted ||
          epoch != _presetLoadEpoch ||
          (userId != null && ref.read(meProvider).value?.id != userId)) {
        return;
      }
      setState(() {
        _presets = [
          for (final item in _presets)
            if (item.id != saved.id)
              item.isLastUsed ? item.copyWith(isLastUsed: false) : item,
          saved,
        ];
      });
    } catch (_) {
      // No bloquea la sesión si falla guardar la última elección.
    }
  }

  void _showEntitlementNotice() {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.modularEntitlementNotice),
        action: !isCasaTibet
            ? SnackBarAction(
                label: l10n.moreMembershipTitle,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PaywallScreen(),
                    ),
                  );
                },
              )
            : null,
      ),
    );
  }

  void _handleEntitlementRejection() {
    if (!mounted) return;
    setState(() {
      _serverRejectedEntitlement = true;
      _loadConfiguration();
    });
    _showEntitlementNotice();
  }

  Future<void> _openModularPartsSheet() async {
    if (_starting) return;
    if (!_canCustomize) {
      _showEntitlementNotice();
      return;
    }

    final epoch = _presetLoadEpoch;
    final userId = ref.read(meProvider).value?.id;
    final result = await showModalBottomSheet<ModularPartsSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ModularPartsSheet(
          parts: widget.track.parts!,
          initialChoices: _choices,
          initialRememberLastChoice: _rememberLastChoice,
          presets: _presets,
          computeTotalSeconds: _estimateSecondsForChoices,
          onSavePreset: _saveNamedPreset,
          onDeletePreset: _deleteNamedPreset,
        ),
      ),
    );
    if (!mounted ||
        result == null ||
        epoch != _presetLoadEpoch ||
        (userId != null && ref.read(meProvider).value?.id != userId)) {
      return;
    }

    setState(() {
      _userModified = true;
      _rememberLastChoice = result.rememberLastChoice;
      _choices = result.choices;
      final preferredPauses = result.appliedPreset != null
          ? _preferredPausesFromPreset(result.appliedPreset!, _choices)
          : null;
      _recomputeDerivedState(preferredPausesSeconds: preferredPauses);
    });
    if (_rememberLastChoice) {
      unawaited(_persistLastUsedPreset());
    }
  }

  Future<void> _start() async {
    final track = widget.track;
    final revision = track.partsRevision;
    if (_starting || revision == null) return;
    final http = ref.read(httpApiServiceProvider);
    final authEpoch = http.authEpoch;
    final epoch = _presetLoadEpoch;
    final userId = ref.read(meProvider).value?.id;
    final token = Object();
    final sound = _backgroundSound;
    setState(() => _startToken = token);

    bool canFinish() =>
        identical(_startToken, token) &&
        http.authEpoch == authEpoch &&
        epoch == _presetLoadEpoch &&
        (userId == null || ref.read(meProvider).value?.id == userId) &&
        (ModalRoute.of(context)?.isCurrent ?? true);

    if (track.hasModularOptions && _canCustomize && _rememberLastChoice) {
      unawaited(_persistLastUsedPreset());
    }

    try {
      final selectedParts = track.hasModularOptions
          ? [for (final entry in _activeEntries) entry.choice.toRenderMap()]
          : null;
      final rendered = await ref
          .read(trackRepositoryProvider)
          .renderTrack(
            track.id,
            revision,
            _partIds,
            _serializePausesMs(_pauses),
            selectedParts: selectedParts,
          );
      if (!mounted || !canFinish()) return;

      final request = PlaybackRequest.fromTrack(
        track.copyWith(hasBackgroundSound: true),
        track.voices.firstOrNull ?? const TrackVoice(),
        TrackAudioFile(
          id: rendered.fileId,
          path: rendered.url,
          duration: rendered.durationMs,
        ),
      );
      final sounds = ref.read(backgroundSoundsRepositoryProvider);
      if (sound == null) {
        sounds.removeSelectedBgSound();
      } else {
        sounds.saveSelectedBgSoundToSharedPreferences(sound);
      }
      ref.read(playerProvider.notifier).prepare(request);
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const PlayerView()));
    } catch (error) {
      if (!mounted || !canFinish()) return;
      if (error is ApiRejectedError &&
          error.code == 'modular_entitlement_required') {
        _handleEntitlementRejection();
        return;
      }
      final l10n = AppLocalizations.of(context)!;
      final conflict = error is ConflictError;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            conflict
                ? l10n.trackConfiguratorConflict
                : l10n.trackConfiguratorError,
          ),
        ),
      );
      if (conflict) ref.invalidate(tracksProvider(trackId: track.id));
    } finally {
      if (mounted && identical(_startToken, token)) {
        setState(() => _startToken = null);
      }
    }
  }

  void _cancelStart() {
    if (_starting) setState(() => _startToken = null);
  }

  void _resetForAccountChange({bool reloadPresets = true}) {
    _presetLoadEpoch++;
    if (!mounted) return;
    setState(() {
      _startToken = null;
      _userModified = false;
      _serverRejectedEntitlement = false;
      _rememberLastChoice = true;
      _presets = const <TrackPreset>[];
      _loadConfiguration(restoreLegacyPauses: reloadPresets);
    });
    if (reloadPresets) {
      _loadPresetsIfModular();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateStreamProvider, (_, next) {
      if (next.hasValue) _resetForAccountChange(reloadPresets: false);
    });
    ref.listen(meProvider.select((state) => state.value?.id), (previous, next) {
      if (next == null) {
        if (previous != null) _cancelStart();
        return;
      }
      final knownPrevious = _activeUserId ?? previous;
      _activeUserId = next;
      if (knownPrevious == null) {
        if (!_userModified && !widget.track.hasModularOptions) {
          setState(() => _loadConfiguration());
        }
        return;
      }
      if (knownPrevious != next) {
        _resetForAccountChange(reloadPresets: next.isNotEmpty);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final totalPause = pauseTotal(_pauses);
    final voiceSeconds = _voiceTotalMs / 1000;
    final minSeconds = voiceSeconds + _minPauseTotal;
    final totalSeconds = voiceSeconds + totalPause;
    final maxSeconds = math.max(minSeconds, voiceSeconds + _budget);
    final totalLabel = _formatSeconds(totalSeconds.floor());
    final remaining = _budget - totalPause;
    final catalog = ref.watch(backgroundSoundCatalogProvider);
    final selectedSound = _backgroundSound;
    final sounds = {
      for (final sound in [?selectedSound, ...catalog.sounds]) sound.id: sound,
    };
    final isModular = widget.track.hasModularOptions;

    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _startToken = null;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.trackConfiguratorTitle, style: theme.textTheme.titleLarge),
          if (!_canCustomize) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.modularEntitlementNotice,
                      style: theme.textTheme.bodyMedium?.copyWith(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text(l10n.trackConfiguratorTotalDuration)),
              Text(totalLabel),
            ],
          ),
          Slider(
            min: minSeconds,
            max: maxSeconds,
            value: totalSeconds.clamp(minSeconds, maxSeconds),
            label: totalLabel,
            semanticFormatterCallback: (value) => _formatSeconds(value.floor()),
            onChanged: _starting || !_canCustomize || _budget <= _minPauseTotal
                ? null
                : (value) => _setTotal(value, minSeconds, maxSeconds),
          ),
          if (isModular) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: _starting ? null : _openModularPartsSheet,
                icon: Icon(
                  _canCustomize ? Icons.tune_rounded : Icons.lock_outline,
                ),
                label: Text(
                  l10n.modularCustomizeParts,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(child: Text(l10n.trackConfiguratorPauses)),
                TextButton(
                  onPressed: _starting || !_canCustomize
                      ? null
                      : () => _setPauses(
                          _clampPausesForCurrentMode(
                            _defaultPausesForSpecs(_specs),
                          ),
                        ),
                  child: Text(l10n.trackConfiguratorReset),
                ),
              ],
            ),
            for (var index = 0; index < _pauses.length; index++)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.trackConfiguratorAfter(
                        _activeEntries[index].part.title,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.trackConfiguratorDecreasePause,
                    onPressed:
                        _starting ||
                            !_canCustomize ||
                            !_specs[index].allowExtraSilence ||
                            _pauses[index] <= _specs[index].clampedMinSeconds
                        ? null
                        : () => _adjustPause(index, -pauseEditStepSeconds),
                    icon: const Icon(Icons.remove),
                  ),
                  Text(_formatSeconds(_pauses[index])),
                  IconButton(
                    tooltip: l10n.trackConfiguratorIncreasePause,
                    onPressed:
                        _starting ||
                            !_canCustomize ||
                            !_specs[index].allowExtraSilence ||
                            remaining <= 0 ||
                            _pauses[index] >= _specs[index].maxSeconds
                        ? null
                        : () => _adjustPause(index, pauseEditStepSeconds),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
          ],
          const SizedBox(height: 16),
          Text(l10n.backgroundSounds),
          DropdownButton<String>(
            isExpanded: true,
            value: selectedSound?.id ?? kNoneBackgroundSoundId,
            items: [
              DropdownMenuItem(
                value: kNoneBackgroundSoundId,
                child: Text(l10n.none),
              ),
              for (final sound in sounds.values)
                DropdownMenuItem(
                  value: sound.id,
                  child: Text(sound.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _starting
                ? null
                : (id) => setState(() => _backgroundSound = sounds[id]),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _starting || widget.track.partsRevision == null
                  ? null
                  : _start,
              child: _starting
                  ? SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: l10n.trackConfiguratorStart,
                      ),
                    )
                  : Text(l10n.trackConfiguratorStart),
            ),
          ),
        ],
      ),
    );
  }

  String _formatSeconds(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
