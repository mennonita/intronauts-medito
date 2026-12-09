import 'package:medito/config/brand.dart';
import 'package:medito/l10n/app_localizations.dart';

enum MinutesQuality { exact, approx, unknown }

sealed class ShareCardData {
  const ShareCardData();

  String? get meditationName => switch (this) {
    SessionCard(:final trackTitle) => trackTitle,
    RecapCard(:final topTrackTitle) => topTrackTitle,
    _ => null,
  };

  String get fileStem => switch (this) {
    SessionCard() => '${brandFileSlug()}-session',
    StreakMilestoneCard() => '${brandFileSlug()}-streak',
    SessionsMilestoneCard() => '${brandFileSlug()}-sessions',
    JourneyCard() => '${brandFileSlug()}-journey',
    StatsCard() => '${brandFileSlug()}-stats',
    RecapCard() => '${brandFileSlug()}-recap',
  };
}

final class SessionCard extends ShareCardData {
  const SessionCard({
    required this.minutes,
    this.trackTitle,
    this.isTimer = false,
  });

  final int minutes;
  final String? trackTitle;
  final bool isTimer;

  @override
  String? get meditationName => isTimer ? null : super.meditationName;
}

final class StreakMilestoneCard extends ShareCardData {
  const StreakMilestoneCard({required this.days});
  final int days;
}

final class SessionsMilestoneCard extends ShareCardData {
  const SessionsMilestoneCard({required this.count});
  final int count;
}

final class JourneyCard extends ShareCardData {
  const JourneyCard({required this.journeyTitle});
  final String journeyTitle;
}

final class StatsCard extends ShareCardData {
  const StatsCard({
    required this.streakDays,
    required this.sessions,
    required this.minutes,
  });

  final int streakDays;
  final int sessions;
  final int minutes;
}

final class RecapCard extends ShareCardData {
  const RecapCard({
    required this.year,
    required this.minutes,
    required this.sessions,
    required this.longestStreak,
    this.topTrackTitle,
    required this.activeDays,
    required this.minutesQuality,
  });

  final int year;
  final int minutes;
  final int sessions;
  final int longestStreak;
  final String? topTrackTitle;
  final int activeDays;
  final MinutesQuality minutesQuality;
}

typedef ShareCardCopy = ({
  String? heading,
  String? number,
  String headline,
  List<String> details,
});

ShareCardCopy shareCardCopy(ShareCardData card, AppLocalizations l10n) =>
    switch (card) {
      SessionCard(:final minutes, :final isTimer) => (
        heading: null,
        number: '$minutes',
        headline: l10n.shareMeditatedMinutes(minutes),
        details: [if (isTimer) l10n.timerTitle],
      ),
      StreakMilestoneCard(:final days) => (
        heading: null,
        number: '$days',
        headline: l10n.milestoneStreak(days),
        details: const [],
      ),
      SessionsMilestoneCard(:final count) => (
        heading: null,
        number: '$count',
        headline: l10n.milestoneSessions(count),
        details: const [],
      ),
      JourneyCard(:final journeyTitle) => (
        heading: null,
        number: null,
        headline: l10n.milestoneJourney(journeyTitle),
        details: const [],
      ),
      StatsCard(:final streakDays, :final sessions, :final minutes) => (
        heading: null,
        number: '$minutes',
        headline: l10n.shareStatsTotals(minutes, sessions, streakDays),
        details: const [],
      ),
      RecapCard(
        :final year,
        :final minutes,
        :final sessions,
        :final longestStreak,
        :final activeDays,
        :final minutesQuality,
      ) =>
        (
          heading: brandCopy(l10n.shareRecapYear(year)),
          number: switch (minutesQuality) {
            MinutesQuality.exact => '$minutes',
            MinutesQuality.approx => l10n.shareApproximateMinutes(minutes),
            MinutesQuality.unknown => '$sessions',
          },
          headline: minutesQuality == MinutesQuality.unknown
              ? l10n.shareRecapSessions(sessions)
              : l10n.shareRecapMinutes(minutes),
          details: [
            if (minutesQuality != MinutesQuality.unknown)
              l10n.shareRecapSessions(sessions),
            l10n.shareRecapActiveDays(activeDays),
            l10n.shareRecapLongestStreak(longestStreak),
          ],
        ),
    };
