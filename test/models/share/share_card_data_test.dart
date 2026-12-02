import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';

void main() {
  final es = lookupAppLocalizations(const Locale('es'));
  final en = lookupAppLocalizations(const Locale('en'));
  final cases = <(ShareCardData, String, String)>[
    (
      const SessionCard(minutes: 1, trackTitle: 'Respira'),
      'Meditaste 1 minuto',
      'You meditated for 1 minute',
    ),
    (
      const SessionCard(minutes: 2, isTimer: true),
      'Meditaste 2 minutos',
      'You meditated for 2 minutes',
    ),
    (
      const StreakMilestoneCard(days: 7),
      '¡Llevas 7 días seguidos!',
      'You’ve practiced 7 days in a row!',
    ),
    (
      const SessionsMilestoneCard(count: 10),
      '¡10 sesiones de práctica!',
      '10 practice sessions!',
    ),
    (
      const JourneyCard(journeyTitle: 'Primeros pasos'),
      'Terminaste «Primeros pasos»',
      'You finished “Primeros pasos”',
    ),
    (
      const StatsCard(streakDays: 2, sessions: 1, minutes: 4),
      '4 minutos · 1 sesión · 2 días seguidos',
      '4 minutes · 1 session · 2 days in a row',
    ),
    (
      const RecapCard(
        year: 2026,
        minutes: 30,
        sessions: 4,
        longestStreak: 2,
        activeDays: 3,
        minutesQuality: MinutesQuality.exact,
      ),
      'Meditaste 30 minutos este año',
      'You meditated for 30 minutes this year',
    ),
  ];

  for (final (data, spanish, english) in cases) {
    test('${data.runtimeType} localiza el texto en español e inglés', () {
      expect(shareCardCopy(data, es).headline, spanish);
      expect(shareCardCopy(data, en).headline, english);
    });
  }

  test('el temporizador conserva su etiqueta sin mostrar un nombre', () {
    const timer = SessionCard(minutes: 3, isTimer: true);
    expect(timer.meditationName, isNull);
    expect(shareCardCopy(timer, es).details, ['Temporizador']);
    expect(shareCardCopy(timer, en).details, ['Timer']);
  });

  test('el resumen presenta la calidad y omite minutos desconocidos', () {
    RecapCard recap(MinutesQuality quality) => RecapCard(
      year: 2026,
      minutes: 20,
      sessions: 3,
      longestStreak: 1,
      activeDays: 1,
      topTrackTitle: 'Respira',
      minutesQuality: quality,
    );
    final approximate = recap(MinutesQuality.approx);
    expect(approximate.meditationName, 'Respira');
    expect(shareCardCopy(approximate, es).number, '20 aprox.');
    expect(shareCardCopy(approximate, en).number, '20 approx.');

    final unknown = recap(MinutesQuality.unknown);
    final copy = shareCardCopy(unknown, es);
    expect(copy.heading, 'Tu año en Intronauts 2026');
    expect(copy.headline, '3 sesiones');
    expect(copy.details, ['Practicaste 1 día', 'Tu racha más larga: 1 día']);
    expect(shareCardCopy(unknown, en).headline, '3 sessions');
  });
}
