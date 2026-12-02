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
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/background_sounds/background_sounds_notifier.dart';
import 'package:medito/providers/meditation/track_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/background_sounds/background_sounds_repository.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/views/player/player_view.dart';

import 'pause_math.dart';

class TrackConfigurator extends ConsumerStatefulWidget {
  const TrackConfigurator({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<TrackConfigurator> createState() => _TrackConfiguratorState();
}

class _TrackConfiguratorState extends ConsumerState<TrackConfigurator> {
  late List<String> _partIds;
  late List<int> _weights;
  late List<int> _pauses;
  late int _voiceTotalMs;
  late int _budget;
  BackgroundSoundsModel? _backgroundSound;
  Object? _startToken;

  bool get _starting => _startToken != null;
  String get _preferenceKey =>
      '${SharedPreferenceConstants.trackPartPausesPrefix}${widget.track.id}';

  @override
  void initState() {
    super.initState();
    _loadPauses();
    final savedSound = ref
        .read(backgroundSoundsRepositoryProvider)
        .getSelectedBgSoundFromSharedPreferences();
    _backgroundSound = savedSound?.id == kNoneBackgroundSoundId
        ? null
        : savedSound;
  }

  @override
  void didUpdateWidget(TrackConfigurator oldWidget) {
    super.didUpdateWidget(oldWidget);
    final track = widget.track;
    if (track.id != oldWidget.track.id ||
        track.partsRevision != oldWidget.track.partsRevision ||
        !listEquals(track.parts, oldWidget.track.parts)) {
      _startToken = null;
      _loadPauses();
    }
  }

  @override
  void dispose() {
    _startToken = null;
    super.dispose();
  }

  void _loadPauses() {
    final parts = widget.track.parts!;
    _partIds = [for (final part in parts) part.id];
    _weights = [
      for (final part in parts.take(parts.length - 1))
        part.defaultPauseAfterMs ~/ 1000,
    ];
    _voiceTotalMs = parts.fold(0, (sum, part) => sum + part.durationMs);
    _budget = pauseBudget(_weights.length, _voiceTotalMs);
    _pauses = clampPauses(_restorePauses() ?? _weights, _budget);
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
    final steps = ((value - minimum) / pauseEditStepSeconds).round().clamp(
      0,
      _budget ~/ pauseEditStepSeconds,
    );
    final target = atMax ? _budget : steps * pauseEditStepSeconds;
    _setPauses(distributePauses(_weights, target, includeRemainder: atMax));
  }

  void _adjustPause(int index, int delta) {
    final current = _pauses[index];
    final remaining = _budget - pauseTotal(_pauses);
    final limit = math.min(maxGapSeconds, current + remaining);
    _setPauses([..._pauses]..[index] = (current + delta).clamp(0, limit));
  }

  Future<void> _start() async {
    final track = widget.track;
    final revision = track.partsRevision;
    if (_starting || revision == null) return;
    final http = ref.read(httpApiServiceProvider);
    final authEpoch = http.authEpoch;
    final token = Object();
    final sound = _backgroundSound;
    setState(() => _startToken = token);

    bool canFinish() =>
        identical(_startToken, token) &&
        http.authEpoch == authEpoch &&
        (ModalRoute.of(context)?.isCurrent ?? true);

    try {
      final rendered = await ref.read(trackRepositoryProvider).renderTrack(
        track.id,
        revision,
        _partIds,
        [for (final pause in _pauses) pause * 1000],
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

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateStreamProvider, (_, next) {
      if (next.hasValue) _cancelStart();
    });
    ref.listen(meProvider.select((state) => state.value?.id), (previous, next) {
      if (previous != null && next != null && previous != next) _cancelStart();
    });

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final parts = widget.track.parts!;
    final totalPause = pauseTotal(_pauses);
    final voiceSeconds = _voiceTotalMs / 1000;
    final totalSeconds = voiceSeconds + totalPause;
    final maxSeconds = voiceSeconds + _budget;
    final totalLabel = _formatSeconds(totalSeconds.floor());
    final remaining = _budget - totalPause;
    final catalog = ref.watch(backgroundSoundCatalogProvider);
    final selectedSound = _backgroundSound;
    final sounds = {
      for (final sound in [?selectedSound, ...catalog.sounds]) sound.id: sound,
    };

    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _startToken = null;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.trackConfiguratorTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text(l10n.trackConfiguratorTotalDuration)),
              Text(totalLabel),
            ],
          ),
          Slider(
            min: voiceSeconds,
            max: maxSeconds,
            value: totalSeconds.clamp(voiceSeconds, maxSeconds),
            label: totalLabel,
            semanticFormatterCallback: (value) => _formatSeconds(value.floor()),
            onChanged: _starting || _budget == 0
                ? null
                : (value) => _setTotal(value, voiceSeconds, maxSeconds),
          ),
          Row(
            children: [
              Expanded(child: Text(l10n.trackConfiguratorPauses)),
              TextButton(
                onPressed: _starting
                    ? null
                    : () => _setPauses(clampPauses(_weights, _budget)),
                child: Text(l10n.trackConfiguratorReset),
              ),
            ],
          ),
          for (var index = 0; index < _pauses.length; index++)
            Row(
              children: [
                Expanded(
                  child: Text(l10n.trackConfiguratorAfter(parts[index].title)),
                ),
                IconButton(
                  tooltip: l10n.trackConfiguratorDecreasePause,
                  onPressed: _starting || _pauses[index] == 0
                      ? null
                      : () => _adjustPause(index, -pauseEditStepSeconds),
                  icon: const Icon(Icons.remove),
                ),
                Text(_formatSeconds(_pauses[index])),
                IconButton(
                  tooltip: l10n.trackConfiguratorIncreasePause,
                  onPressed:
                      _starting ||
                          remaining == 0 ||
                          _pauses[index] == maxGapSeconds
                      ? null
                      : () => _adjustPause(index, pauseEditStepSeconds),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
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
