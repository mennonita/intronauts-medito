import 'dart:math' as math;

const maxGapSeconds = 600;
const pauseEditStepSeconds = 15;
const _roundingStepSeconds = 5;
const _maxSessionSeconds = 7200;

int pauseBudget(int gapCount, int voiceTotalMs) => math.min(
  gapCount * maxGapSeconds,
  math.max(0, (_maxSessionSeconds * 1000 - voiceTotalMs) ~/ 1000),
);

int pauseTotal(List<int> pauses) => pauses.fold(0, (sum, pause) => sum + pause);

List<int> clampPauses(List<int> pauses, int budget) {
  final clamped = [for (final pause in pauses) pause.clamp(0, maxGapSeconds)];
  return pauseTotal(clamped) <= budget
      ? clamped
      : distributePauses(clamped, budget);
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
