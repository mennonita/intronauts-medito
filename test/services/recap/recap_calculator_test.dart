import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/local_audio_completed.dart';
import 'package:medito/services/practice/session_duration_store.dart';
import 'package:medito/services/recap/recap_calculator.dart';

LocalAudioCompleted session(String id, DateTime local) =>
    LocalAudioCompleted(id: id, timestamp: local.millisecondsSinceEpoch);

void main() {
  test('release windows change on calendar month boundaries', () {
    expect(homeRecapYear(DateTime(2025, 11, 30, 23, 59)), isNull);
    expect(releasedRecapYears(DateTime(2025, 11, 30)), [2024, 2023]);
    expect(homeRecapYear(DateTime(2025, 12)), 2025);
    expect(releasedRecapYears(DateTime(2025, 12)), [2025, 2024]);
    expect(homeRecapYear(DateTime(2026, 1, 31, 23, 59)), 2025);
    expect(homeRecapYear(DateTime(2026, 2)), isNull);
    expect(releasedRecapYears(DateTime(2026, 2)), [2025, 2024]);
    expect(releasedRecapYears(DateTime(2026, 12)), [2026, 2025]);
  });

  test('the current cutoff reassigns stored dates across years', () {
    final history = [
      session('timer-60', DateTime(2025, 12, 29, 12)),
      session('timer-60', DateTime(2025, 12, 30, 12)),
      session('timer-60', DateTime(2025, 12, 31, 23, 50)),
      session('timer-60', DateTime(2026, 1, 1, 0, 10)),
      session('timer-60', DateTime(2026, 1, 2, 12)),
      session('timer-60', DateTime(2026, 1, 3, 12)),
      session('timer-60', DateTime(2026, 1, 4, 12)),
    ];
    YearlyRecap? recap(int year, int cutoffHours) => calculateYearlyRecap(
      year: year,
      history: history,
      dayCutoff: Duration(hours: cutoffHours),
    );

    expect(recap(2025, 0)?.sessions, 3);
    final afterMidnight = recap(2025, 3)!;
    expect(afterMidnight.sessions, 4);
    expect(afterMidnight.activeDays, 3);
    expect(afterMidnight.longestStreak, 3);
    expect(recap(2026, 0)?.sessions, 4);
    expect(recap(2026, 3)?.sessions, 3);
    expect(recap(2025, 0)?.sessions, 3);
    expect(recap(2025, -2), isNull);
    expect(recap(2026, -2)?.sessions, 5);
  });

  test('cutoff exactly at the late session keeps it in its year', () {
    final history = [
      session('timer-60', DateTime(2025, 12, 29, 23, 50)),
      session('timer-60', DateTime(2025, 12, 30, 23, 50)),
      session('timer-60', DateTime(2025, 12, 31, 23, 50)),
    ];
    final recap = calculateYearlyRecap(
      year: 2025,
      history: history,
      dayCutoff: const Duration(hours: 23, minutes: 50),
    )!;
    expect(recap.sessions, 3);
    expect(recap.activeMonth, DateTime.december);
  });

  test('three actual sessions are required, even on the same day', () {
    final date = DateTime(2025, 6, 1, 12);
    final history = [
      session('timer-60', date),
      session('manual2', date),
      session('streak-freeze', date),
      session('dummy-track-1', date),
      session('guided', DateTime(2024, 12, 30)),
    ];
    YearlyRecap? recap() => calculateYearlyRecap(
      year: 2025,
      history: history,
      dayCutoff: Duration.zero,
    );
    expect(recap(), isNull);
    history.add(session('guided', date));
    expect(recap()?.sessions, 3);
    expect(recap()?.activeDays, 1);
  });

  test(
    'exact durations beat catalog estimates and seconds are summed first',
    () {
      final guided = session('guided', DateTime(2025, 10, 6));
      final manual = session('manual1', DateTime(2025, 10, 7));
      final recap = calculateYearlyRecap(
        year: 2025,
        history: [guided, manual, session('timer-40', DateTime(2025, 10, 8))],
        dayCutoff: Duration.zero,
        trackTitles: {'guided': 'Volver a la calma'},
        trackDurations: {'guided': 600},
        sessionDurations: {
          SessionDurationStore.sessionKey(guided.id, guided.timestamp): 40,
          SessionDurationStore.sessionKey(manual.id, manual.timestamp): 40,
          'orphan@0': 600,
        },
      )!;

      expect(recap.minutesQuality, RecapMinutesQuality.exact);
      expect(recap.minutes, 2);
      expect(recap.topTrackTitle, 'Volver a la calma');
      expect(
        (recap.guidedPercent, recap.timerPercent, recap.otherPercent),
        (34, 33, 33),
      );
    },
  );

  test('estimates or missing durations mark available minutes approximate', () {
    final timer = session('timer-120', DateTime(2025, 4, 1));
    final guided = session('guided', DateTime(2025, 4, 2));
    final manual = session('manual3', DateTime(2025, 4, 3));
    YearlyRecap recap(
      List<LocalAudioCompleted> history, {
      Map<String, int> catalog = const {},
    }) => calculateYearlyRecap(
      year: 2025,
      history: history,
      dayCutoff: Duration.zero,
      trackDurations: catalog,
    )!;

    final estimated = recap([timer, guided, guided], catalog: {'guided': 90});
    expect(estimated.minutes, 5);
    expect(estimated.minutesQuality, RecapMinutesQuality.approx);
    final partial = recap([timer, guided, manual]);
    expect(partial.minutes, 2);
    expect(partial.minutesQuality, RecapMinutesQuality.approx);
    final unknown = recap([
      guided,
      manual,
      session('timer-bad', DateTime(2025)),
    ]);
    expect(unknown.minutes, 0);
    expect(unknown.minutesQuality, RecapMinutesQuality.unknown);
  });

  test(
    'favorite compares counts, then played and estimated time, then title',
    () {
      final date = DateTime(2025, 3, 1);
      final short = session('short', date);
      final long = session('long', date);
      final timer = session('timer-600', date);
      final manual = session('manual4', date);
      final titles = {'short': 'Abrir espacio', 'long': 'Volver a la calma'};
      YearlyRecap recap(
        List<LocalAudioCompleted> history, {
        Map<String, int> durations = const {'short': 60, 'long': 120},
        Map<String, int> exact = const {},
        Map<String, String>? trackTitles,
      }) => calculateYearlyRecap(
        year: 2025,
        history: history,
        dayCutoff: Duration.zero,
        trackDurations: durations,
        sessionDurations: exact,
        trackTitles: trackTitles ?? titles,
      )!;

      expect(recap([long, short, short]).topTrackTitle, titles['short']);
      expect(recap([long, short, manual]).topTrackTitle, titles['long']);
      expect(
        recap(
          [long, short, timer],
          durations: {'short': 120, 'long': 120},
        ).topTrackTitle,
        titles['short'],
      );
      expect(
        recap(
          [long, short, timer],
          exact: {
            SessionDurationStore.sessionKey(short.id, short.timestamp): 180,
          },
        ).topTrackTitle,
        titles['short'],
      );
      expect(
        recap(
          [long, short, timer],
          trackTitles: {'short': titles['short']!},
        ).topTrackTitle,
        isNull,
      );
      expect(recap([timer, timer, manual]).topTrackTitle, isNull);
      expect(
        recap(
          [long, short, timer],
          durations: {'short': 120, 'long': 120},
          trackTitles: {'short': 'Ánimo', 'long': 'Volver'},
        ).topTrackTitle,
        'Ánimo',
      );
    },
  );

  test('streak stays inside year and month counts sessions, not days', () {
    final recap = calculateYearlyRecap(
      year: 2025,
      history: [
        session('timer-60', DateTime(2024, 12, 31)),
        for (final day in [3, 2, 1])
          session('timer-60', DateTime(2025, 1, day)),
        for (final minute in [0, 1, 2, 3])
          session('timer-60', DateTime(2025, 3, 10, 8, minute)),
      ],
      dayCutoff: Duration.zero,
    )!;
    expect(recap.sessions, 7);
    expect(recap.activeDays, 4);
    expect(recap.longestStreak, 3);
    expect(recap.activeMonth, DateTime.march);
    expect(
      (recap.guidedPercent, recap.timerPercent, recap.otherPercent),
      (0, 100, 0),
    );
  });
}
