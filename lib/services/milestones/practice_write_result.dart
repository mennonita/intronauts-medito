import 'package:medito/models/local_all_stats.dart';

class StatsSnapshot {
  const StatsSnapshot({
    required this.sessions,
    required this.currentStreak,
    required this.longestStreak,
  });

  StatsSnapshot.fromStats(LocalAllStats stats)
    : sessions = stats.totalTracksCompleted,
      currentStreak = stats.streakCurrent,
      longestStreak = stats.streakLongest;

  final int sessions;
  final int currentStreak;
  final int longestStreak;
}

class PracticeWriteResult {
  const PracticeWriteResult({
    required this.before,
    required this.after,
    required this.accountKey,
    this.journeyId,
    this.journeyOrigin,
  });

  final StatsSnapshot before;
  final StatsSnapshot after;
  final String accountKey;
  final String? journeyId;
  final Object? journeyOrigin;
}

bool crossedJourney(
  String packId,
  Map<String, List<String>>? catalog,
  List<String>? before,
  List<String>? after,
) {
  final tracks = catalog?[packId];
  if (tracks == null || tracks.isEmpty) return false;
  final previous = before?.toSet() ?? const <String>{};
  final current = after?.toSet() ?? const <String>{};
  return tracks.every(current.contains) && !tracks.every(previous.contains);
}
