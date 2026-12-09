import 'dart:math' as math;

const maxGapSeconds = 600;
const pauseEditStepSeconds = 15;
const _roundingStepSeconds = 5;
const _maxSessionSeconds = 7200;
const _weightEpsilon = 1e-9;

/// Restricciones y peso de silencio para el espacio posterior a una parte activa.
class PauseGapSpec {
  const PauseGapSpec({
    this.minPauseSeconds = 0,
    this.allowExtraSilence = true,
    this.silenceWeight = 1.0,
    this.defaultPauseSeconds = 0,
  });

  final int minPauseSeconds;
  final bool allowExtraSilence;
  final double silenceWeight;
  final int defaultPauseSeconds;

  int get clampedMinSeconds => minPauseSeconds.clamp(0, maxGapSeconds);

  int get maxSeconds => allowExtraSilence ? maxGapSeconds : clampedMinSeconds;

  bool get isLegacyDefault =>
      clampedMinSeconds == 0 && allowExtraSilence && silenceWeight == 1.0;
}

int pauseBudget(int gapCount, int voiceTotalMs) => math.min(
  gapCount * maxGapSeconds,
  math.max(0, (_maxSessionSeconds * 1000 - voiceTotalMs) ~/ 1000),
);

int pauseTotal(List<int> pauses) => pauses.fold(0, (sum, pause) => sum + pause);

int minPauseTotal(List<PauseGapSpec> specs) =>
    specs.fold(0, (sum, spec) => sum + spec.clampedMinSeconds);

/// Presupuesto total de pausas respetando el mínimo de cada parte, los topes
/// fijos (`allowExtraSilence == false`), `maxGapSeconds` y el límite de sesión.
int maxPauseBudgetForSpecs(List<PauseGapSpec> specs, int voiceTotalMs) {
  final minTotal = minPauseTotal(specs);
  final capacity = specs.fold(0, (sum, spec) => sum + spec.maxSeconds);
  final sessionCap = math.max(
    0,
    (_maxSessionSeconds * 1000 - voiceTotalMs) ~/ 1000,
  );
  return math.max(minTotal, math.min(capacity, sessionCap));
}

List<int> clampPauses(List<int> pauses, int budget) {
  final clamped = [for (final pause in pauses) pause.clamp(0, maxGapSeconds)];
  return pauseTotal(clamped) <= budget
      ? clamped
      : distributePauses(clamped, budget);
}

List<int> clampWeightedPauses(
  List<int> pauses,
  List<PauseGapSpec> specs,
  int budget,
) {
  if (specs.isEmpty) return const <int>[];
  final clamped = [
    for (var index = 0; index < specs.length; index++)
      (index < pauses.length ? pauses[index] : specs[index].clampedMinSeconds)
          .clamp(specs[index].clampedMinSeconds, specs[index].maxSeconds),
  ];
  final effectiveBudget = math.max(minPauseTotal(specs), budget);
  if (pauseTotal(clamped) <= effectiveBudget) return clamped;

  final rescaleSpecs = [
    for (var index = 0; index < specs.length; index++)
      PauseGapSpec(
        minPauseSeconds: specs[index].clampedMinSeconds,
        allowExtraSilence: specs[index].allowExtraSilence,
        silenceWeight: (clamped[index] - specs[index].clampedMinSeconds) > 0
            ? (clamped[index] - specs[index].clampedMinSeconds).toDouble()
            : specs[index].silenceWeight,
      ),
  ];
  return distributeWeightedPauses(rescaleSpecs, effectiveBudget);
}

/// Reparte silencio extra proporcionalmente a `silenceWeight` por encima de
/// cada `minPauseSeconds`, dejando fijas las partes con `allowExtraSilence == false`.
List<int> distributeWeightedPauses(
  List<PauseGapSpec> specs,
  int target, {
  bool includeRemainder = false,
}) {
  if (specs.isEmpty) return const <int>[];
  final pauses = [for (final spec in specs) spec.clampedMinSeconds];
  final minTotal = pauseTotal(pauses);
  final maxTotal = specs.fold(0, (sum, spec) => sum + spec.maxSeconds);
  final clampedTarget = target.clamp(minTotal, maxTotal);
  var remaining = clampedTarget - minTotal;
  if (remaining <= 0) return pauses;

  var open = [
    for (var index = 0; index < specs.length; index++)
      if (specs[index].allowExtraSilence && pauses[index] < maxGapSeconds)
        index,
  ];

  while (open.isNotEmpty && remaining > 0) {
    final weightSum = open.fold(
      0.0,
      (sum, index) => sum + math.max(0.0, specs[index].silenceWeight),
    );
    // Reparte por igual cuando los espacios flexibles restantes tienen peso cero.
    final divisor = weightSum <= 0.0 ? open.length.toDouble() : weightSum;
    double weightFor(int index) =>
        weightSum <= 0.0 ? 1.0 : math.max(0.0, specs[index].silenceWeight);

    final capped = <int>{};
    for (final index in open) {
      final room = maxGapSeconds - pauses[index];
      if (remaining * weightFor(index) + _weightEpsilon >= room * divisor) {
        capped.add(index);
      }
    }

    if (capped.isEmpty) {
      for (final index in open) {
        final room = maxGapSeconds - pauses[index];
        final rawShare = remaining * (weightFor(index) / divisor);
        final stepped =
            ((rawShare + _weightEpsilon) / _roundingStepSeconds).floor() *
            _roundingStepSeconds;
        pauses[index] += math.min(room, stepped);
      }
      break;
    }

    for (final index in capped) {
      remaining -= maxGapSeconds - pauses[index];
      pauses[index] = maxGapSeconds;
    }
    open = [
      for (final index in open)
        if (!capped.contains(index)) index,
    ];
  }

  var leftover = clampedTarget - pauseTotal(pauses);
  bool hasWeightedStepRoom() => Iterable<int>.generate(specs.length).any(
    (index) =>
        specs[index].allowExtraSilence &&
        specs[index].silenceWeight > 0 &&
        pauses[index] + _roundingStepSeconds <= maxGapSeconds,
  );

  while (leftover >= _roundingStepSeconds) {
    final roundWeighted = hasWeightedStepRoom();
    var progressed = false;
    for (var index = 0; index < pauses.length; index++) {
      if (leftover < _roundingStepSeconds) break;
      if (!specs[index].allowExtraSilence) continue;
      if (pauses[index] + _roundingStepSeconds > maxGapSeconds) continue;
      if (roundWeighted && specs[index].silenceWeight <= 0) continue;
      pauses[index] += _roundingStepSeconds;
      leftover -= _roundingStepSeconds;
      progressed = true;
    }
    if (!progressed) break;
  }

  if (includeRemainder && leftover > 0) {
    while (leftover > 0) {
      final preferWeighted = Iterable<int>.generate(specs.length).any(
        (index) =>
            specs[index].allowExtraSilence &&
            specs[index].silenceWeight > 0 &&
            pauses[index] < maxGapSeconds,
      );
      var progressed = false;
      for (var index = 0; index < pauses.length && leftover > 0; index++) {
        if (!specs[index].allowExtraSilence) continue;
        final room = maxGapSeconds - pauses[index];
        if (room <= 0) continue;
        if (preferWeighted && specs[index].silenceWeight <= 0) continue;
        final add = math.min(leftover, room);
        pauses[index] += add;
        leftover -= add;
        progressed = true;
      }
      if (!progressed) break;
    }
  }

  return pauses;
}

List<int> distributePauses(
  List<int> weights,
  int target, {
  bool includeRemainder = false,
}) {
  final total = target.clamp(0, weights.length * maxGapSeconds);
  final pauses = List.filled(weights.length, 0);
  var open = List.generate(weights.length, (index) => index);
  var remaining = total;

  while (open.isNotEmpty && remaining > 0) {
    final weightSum = open.fold(0, (sum, index) => sum + weights[index]);
    // Reparte por igual cuando los espacios restantes tienen peso cero.
    final divisor = weightSum == 0 ? open.length : weightSum;
    int shareNumerator(int index) =>
        remaining * (weightSum == 0 ? 1 : weights[index]);
    final capped = {
      for (final index in open)
        if (shareNumerator(index) >= maxGapSeconds * divisor) index,
    };
    if (capped.isEmpty) {
      for (final index in open) {
        pauses[index] =
            (shareNumerator(index) ~/ (divisor * _roundingStepSeconds)) *
            _roundingStepSeconds;
      }
      break;
    }
    for (final index in capped) {
      pauses[index] = maxGapSeconds;
    }
    remaining -= capped.length * maxGapSeconds;
    open = [
      for (final index in open)
        if (!capped.contains(index)) index,
    ];
  }

  var leftover = total - pauseTotal(pauses);
  bool weightedRoom() => Iterable<int>.generate(
    weights.length,
  ).any((index) => weights[index] > 0 && pauses[index] < maxGapSeconds);
  final roundWeighted = weightedRoom();
  for (var index = 0; index < pauses.length; index++) {
    if (leftover < _roundingStepSeconds) break;
    if (pauses[index] == maxGapSeconds) continue;
    if (roundWeighted && weights[index] == 0) continue;
    pauses[index] += _roundingStepSeconds;
    leftover -= _roundingStepSeconds;
  }
  if (includeRemainder && leftover > 0) {
    final remainderWeighted = weightedRoom();
    final index = Iterable<int>.generate(pauses.length).firstWhere(
      (index) =>
          pauses[index] < maxGapSeconds &&
          (!remainderWeighted || weights[index] > 0),
    );
    pauses[index] += leftover;
  }
  return pauses;
}
