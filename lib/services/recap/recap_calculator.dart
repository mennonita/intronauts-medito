import 'package:medito/models/local_audio_completed.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/services/practice/session_duration_store.dart';
import 'package:medito/utils/day_boundary.dart';
import 'package:medito/utils/practice_history.dart';
import 'package:medito/utils/stats_updater.dart' show isManualSession;

enum RecapMinutesQuality { exact, approx, unknown }

class YearlyRecap {
  const YearlyRecap({
    required this.year,
    required this.minutes,
    required this.minutesQuality,
    required this.sessions,
    required this.activeDays,
    required this.longestStreak,
    required this.activeMonth,
    required this.guidedPercent,
    required this.timerPercent,
    required this.otherPercent,
    this.topTrackTitle,
  });

  final int year;
  final int minutes;
  final RecapMinutesQuality minutesQuality;
  final int sessions;
  final int activeDays;
  final int longestStreak;
  final int activeMonth;
  final int guidedPercent;
  final int timerPercent;
  final int otherPercent;
  final String? topTrackTitle;
}

int? homeRecapYear(DateTime now) => switch (now.month) {
  DateTime.december => now.year,
  DateTime.january => now.year - 1,
  _ => null,
};

List<int> releasedRecapYears(DateTime now) {
  final latest = now.month == DateTime.december ? now.year : now.year - 1;
  return [latest, latest - 1];
}

YearlyRecap? calculateYearlyRecap({
  required int year,
  required Iterable<LocalAudioCompleted> history,
  required Duration dayCutoff,
  Map<String, int> sessionDurations = const {},
  Map<String, int> trackDurations = const {},
  Map<String, String> trackTitles = const {},
}) {
  final days = <DateTime>{};
  final months = List.filled(12, 0);
  final counts = List.filled(3, 0);
  final guided = <String, ({int count, int seconds})>{};
  var seconds = 0;
  var known = 0;
  var estimated = false;

  for (final session in history) {
    if (!PracticeHistory.isPracticeSession(session)) continue;
    // Usa la fecha guardada y el corte de este dispositivo. Las correcciones
    // locales del calendario no cambian el año del resumen.
    final day = dayOf(
      DateTime.fromMillisecondsSinceEpoch(session.timestamp),
      dayCutoff,
    );
    if (day.year != year) continue;
    days.add(DateTime.utc(day.year, day.month, day.day));
    months[day.month - 1]++;

    final timer =
        isTimerSessionId(session.id) || session.id == kLegacyTimerTrackId;
    final manual = isManualSession(session);
    final exact = timer
        ? timerSessionDuration(session.id)?.inSeconds
        : sessionDurations[SessionDurationStore.sessionKey(
            session.id,
            session.timestamp,
          )];
    int? duration = exact != null && exact >= 0 ? exact : null;

    if (timer) {
      counts[1]++;
    } else if (manual) {
      counts[2]++;
    } else {
      counts[0]++;
      final estimate = trackDurations[session.id];
      if (duration == null && estimate != null && estimate > 0) {
        duration = estimate;
        estimated = true;
      }
      final previous = guided[session.id] ?? (count: 0, seconds: 0);
      guided[session.id] = (
        count: previous.count + 1,
        seconds: previous.seconds + (duration ?? 0),
      );
    }
    if (duration != null) {
      seconds += duration;
      known++;
    }
  }

  final sessions = counts.reduce((a, b) => a + b);
  if (sessions < 3) return null;

  final favorites = guided.keys.toList()
    ..sort((a, b) {
      final byCount = guided[b]!.count.compareTo(guided[a]!.count);
      if (byCount != 0) return byCount;
      final bySeconds = guided[b]!.seconds.compareTo(guided[a]!.seconds);
      if (bySeconds != 0) return bySeconds;
      final aTitle = _titleSortKey(trackTitles[a]);
      final bTitle = _titleSortKey(trackTitles[b]);
      if (aTitle.isEmpty != bTitle.isEmpty) return aTitle.isEmpty ? 1 : -1;
      final byTitle = aTitle.compareTo(bTitle);
      return byTitle == 0 ? a.compareTo(b) : byTitle;
    });
  final favorite = favorites.firstOrNull;
  final title = trackTitles[favorite]?.trim();
  final proportions = _percentages(counts, sessions);

  return YearlyRecap(
    year: year,
    minutes: seconds ~/ 60,
    minutesQuality: known == 0
        ? RecapMinutesQuality.unknown
        : estimated || known != sessions
        ? RecapMinutesQuality.approx
        : RecapMinutesQuality.exact,
    sessions: sessions,
    activeDays: days.length,
    longestStreak: _longestStreak(days),
    // Si dos meses empatan, se conserva el primero del año.
    activeMonth: months.indexOf(months.reduce((a, b) => a > b ? a : b)) + 1,
    guidedPercent: proportions[0],
    timerPercent: proportions[1],
    otherPercent: proportions[2],
    topTrackTitle: title == null || title.isEmpty ? null : title,
  );
}

// Las vocales con acento se ordenan con su vocal. La ñ va entre n y o.
String _titleSortKey(String? title) =>
    (title ?? '').trim().toLowerCase().replaceAllMapped(
      RegExp('[áéíóúüñ]'),
      (match) => switch (match[0]) {
        'á' => 'a',
        'é' => 'e',
        'í' => 'i',
        'ó' => 'o',
        'ú' || 'ü' => 'u',
        _ => 'n\uffff',
      },
    );

int _longestStreak(Set<DateTime> days) {
  final sorted = days.toList()..sort();
  var longest = 0;
  var run = 0;
  DateTime? previous;
  for (final day in sorted) {
    run = previous != null && day.difference(previous).inDays == 1
        ? run + 1
        : 1;
    if (run > longest) longest = run;
    previous = day;
  }
  return longest;
}

List<int> _percentages(List<int> counts, int total) {
  final percentages = [for (final count in counts) count * 100 ~/ total];
  final remainderOrder = [0, 1, 2]
    ..sort((a, b) {
      final remainder = (counts[b] * 100 % total).compareTo(
        counts[a] * 100 % total,
      );
      return remainder == 0 ? a.compareTo(b) : remainder;
    });
  final remaining = 100 - percentages.reduce((a, b) => a + b);
  for (final index in remainderOrder.take(remaining)) {
    percentages[index]++;
  }
  return percentages;
}
