import 'package:flutter/foundation.dart';

import 'practice_write_result.dart';

typedef JourneyOrigin = ({
  String packId,
  Object owner,
  bool Function() isOpen,
  bool Function() isCovered,
  Map<String, List<String>>? Function() readCatalog,
});

typedef GuidedPlayback = ({
  Object id,
  String trackId,
  int startedAt,
  int durationMs,
  int accountGeneration,
  JourneyOrigin? journey,
});

/// Intercambio en memoria entre el guardado local y las pantallas.
class PracticeWriteResults
    extends ValueNotifier<Map<Object, PracticeWriteResult>> {
  PracticeWriteResults() : super(const {});

  static final instance = PracticeWriteResults();

  GuidedPlayback? _guided;
  JourneyOrigin? _journey;
  String? _journeyTrack;

  void openJourneyTrack(String trackId, JourneyOrigin origin) {
    _journeyTrack = trackId;
    _journey = origin;
  }

  void closeJourneyTrack(Object owner) {
    if (!identical(_journey?.owner, owner)) return;
    _journey = null;
    _journeyTrack = null;
  }

  void watchGuided({
    required Object id,
    required String trackId,
    required int startedAt,
    required int durationMs,
    required int accountGeneration,
  }) {
    _guided = (
      id: id,
      trackId: trackId,
      startedAt: startedAt,
      durationMs: durationMs,
      accountGeneration: accountGeneration,
      journey:
          trackId == _journeyTrack &&
              _journey?.isOpen() == true &&
              _journey?.isCovered() == true
          ? _journey
          : null,
    );
  }

  GuidedPlayback? matchGuided(String trackId, int timestamp, int generation) {
    final guided = _guided;
    // La confirmación guiada trae la pista y la hora de fin. Se vincula
    // al inicio vigente solo si el fin corresponde a ese intervalo.
    if (guided == null ||
        guided.trackId != trackId ||
        timestamp < guided.startedAt ||
        generation != guided.accountGeneration ||
        value.containsKey(guided.id)) {
      return null;
    }
    return guided;
  }

  void publish(Object id, PracticeWriteResult result) {
    if (value.containsKey(id)) return;
    if (_guided?.id == id) _guided = null;
    // Acota las corridas sin pantalla final y las confirmaciones recuperadas.
    final next = Map<Object, PracticeWriteResult>.of(value);
    if (next.length >= 32) next.remove(next.keys.first);
    value = Map.unmodifiable(next..[id] = result);
  }

  void forget(Object id) {
    if (_guided?.id == id) _guided = null;
    if (value.containsKey(id)) {
      value = Map.unmodifiable(Map.of(value)..remove(id));
    }
  }

  void clear() {
    _guided = null;
    _journey = null;
    _journeyTrack = null;
    value = const {};
  }
}
