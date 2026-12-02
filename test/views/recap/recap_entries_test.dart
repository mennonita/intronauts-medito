import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/recap/recap_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:medito/views/home/widgets/recap/recap_home_card.dart';
import 'package:medito/views/recap/recap_entry_tile.dart';
import 'package:medito/views/recap/recap_story.dart';
import 'package:shared_preferences/shared_preferences.dart';

YearlyRecap _recap(int year) => YearlyRecap(
  year: year,
  minutes: 3,
  minutesQuality: RecapMinutesQuality.exact,
  sessions: 3,
  activeDays: 3,
  longestStreak: 3,
  activeMonth: DateTime.july,
  guidedPercent: 0,
  timerPercent: 100,
  otherPercent: 0,
);

void main() {
  testWidgets('home hide persists by account and year without hiding Stats', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    Future<void> showEntries(DateTime date, String key) async {
      await tester.pumpWidget(const SizedBox.shrink());
      final account = (key: key, historyEpoch: 0, playbackEpoch: 0);
      final entries = [
        for (final year in releasedRecapYears(date))
          (account: account, recap: _recap(year)),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            recapDateProvider.overrideWithValue(date),
            recapEntriesProvider.overrideWithValue(entries),
            recapAccountReaderProvider.overrideWithValue(() => account),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('es'),
            home: const Scaffold(
              body: Column(children: [RecapHomeCard(), RecapEntryTile()]),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await showEntries(DateTime(2025, 12, 1), 'account-a');
    expect(find.text('Tu año en Intronauts 2025'), findsOneWidget);
    await tester.tap(find.text('Ocultar'));
    await tester.pump();
    expect(prefs.getBool('recap_hidden_account-a_2025'), isTrue);
    expect(find.text('Tu año en Intronauts 2025'), findsNothing);
    expect(find.text('Tu año 2025'), findsOneWidget);
    expect(find.text('Tu año 2024'), findsOneWidget);

    await showEntries(DateTime(2026, 1, 31), 'account-a');
    expect(find.text('Tu año en Intronauts 2025'), findsNothing);

    await showEntries(DateTime(2026, 1, 31), 'account-b');
    expect(find.text('Tu año en Intronauts 2025'), findsOneWidget);

    await showEntries(DateTime(2026, 2, 1), 'account-b');
    expect(find.text('Tu año en Intronauts 2025'), findsNothing);
    await tester.tap(find.text('Tu año 2024'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RecapStory), findsOneWidget);
    expect(find.text('Tu año en Intronauts 2024'), findsOneWidget);

    await showEntries(DateTime(2026, 12, 1), 'account-a');
    expect(find.text('Tu año en Intronauts 2026'), findsOneWidget);
  });
}
