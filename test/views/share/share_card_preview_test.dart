import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/views/share/share_card.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';

Widget _host(ShareCardData data, {ValueNotifier<bool>? active}) => MaterialApp(
  locale: const Locale('es'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => ShareCardPreviewSheet.show(
          context,
          data: data,
          accountActive: active,
        ),
        child: const Icon(Icons.share),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.share));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('historia por defecto, cuadrado y nombre opcional', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SessionCard(minutes: 10, trackTitle: 'Respira')),
    );
    await _open(tester);

    final card = find.byType(ShareCard);
    expect(tester.getSize(card), const Size(360, 640));
    expect(find.text('Respira'), findsOneWidget);
    await tester.tap(find.text('Cuadrado'));
    await tester.pumpAndSettle();
    expect(tester.getSize(card), const Size(360, 360));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('Respira'), findsNothing);
  });

  testWidgets('temporizador fijo y cuenta inactiva cierran la vista', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    await tester.pumpWidget(
      _host(const SessionCard(minutes: 2, isTimer: true), active: active),
    );
    await _open(tester);
    expect(find.text('Temporizador'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);

    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardPreviewSheet), findsNothing);
    await _open(tester);
    expect(find.byType(ShareCardPreviewSheet), findsNothing);
  });

  testWidgets('solo se dibujan las métricas y el título público', (
    tester,
  ) async {
    final cards = [
      const SessionCard(minutes: 1, trackTitle: 'Respira'),
      const SessionCard(minutes: 1, isTimer: true),
      const StreakMilestoneCard(days: 7),
      const SessionsMilestoneCard(count: 10),
      const JourneyCard(journeyTitle: 'Primeros pasos'),
      const StatsCard(streakDays: 7, sessions: 10, minutes: 30),
      for (final quality in MinutesQuality.values)
        RecapCard(
          year: 2026,
          minutes: 30,
          sessions: 10,
          longestStreak: 7,
          activeDays: 8,
          topTrackTitle: 'Respira',
          minutesQuality: quality,
        ),
    ];
    for (final data in cards) {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: ShareCard(data: data, format: ShareCardFormat.square),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(ShareCard),
              matching: find.byType(Text),
            ),
          )
          .map((widget) => widget.data ?? widget.textSpan!.toPlainText())
          .join(' ');
      expect(
        text,
        isNot(matches(RegExp(r'\b\d{1,2}:\d\d\b|\b\d{4}[-/]\d{2}|@'))),
      );
      expect(text.contains('2026'), data is RecapCard);
      if (data is RecapCard) {
        expect(
          text.contains('aprox.'),
          data.minutesQuality == MinutesQuality.approx,
        );
        expect(
          text.contains('minutos'),
          data.minutesQuality != MinutesQuality.unknown,
        );
      }
    }
  });
}
