import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:medito/views/recap/recap_story.dart';
import 'package:medito/views/share/share_card.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';
import 'package:mocktail/mocktail.dart';

class _StatsManager extends Mock implements StatsManager {}

YearlyRecap _recap({
  RecapMinutesQuality quality = RecapMinutesQuality.approx,
  String? favorite = 'Respirar',
}) => YearlyRecap(
  year: 2025,
  minutes: 7,
  minutesQuality: quality,
  sessions: 5,
  activeDays: 4,
  longestStreak: 2,
  activeMonth: DateTime.january,
  guidedPercent: 60,
  timerPercent: 20,
  otherPercent: 20,
  topTrackTitle: favorite,
);

Future<void> _open(
  WidgetTester tester,
  YearlyRecap recap, {
  bool autoAdvance = false,
  bool Function()? isCurrentAccount,
  StatsManager? manager,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (manager != null) statsManagerProvider.overrideWithValue(manager),
      ],
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: !autoAdvance),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openRecapStory(
                context,
                recap,
                isCurrentAccount: isCurrentAccount ?? () => true,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _next(WidgetTester tester, [int count = 1]) async {
  for (var i = 0; i < count; i++) {
    await tester.tap(find.byTooltip('Siguiente'));
    await tester.pump();
  }
}

void main() {
  testWidgets('tap and swipe reveal six slides and share the same card', (
    tester,
  ) async {
    await _open(tester, _recap());
    expect(find.text('Tu año en Intronauts 2025'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(6));

    final page = tester.getRect(find.byType(PageView));
    await tester.tapAt(Offset(page.right - 40, page.center.dy));
    await tester.pump();
    expect(find.text('Meditaste 7 (aprox.) minutos este año'), findsOneWidget);
    expect(
      find.text('Guiadas 60% · Temporizador 20% · Otras 20%'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-430, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Practicaste 4 días'), findsOneWidget);
    expect(find.text('Tu racha más larga: 2 días'), findsOneWidget);
    await _next(tester);
    expect(find.text('Tu meditación favorita'), findsOneWidget);
    expect(find.text('Respirar'), findsOneWidget);
    await _next(tester);
    expect(find.text('Tu mes más activo'), findsOneWidget);
    expect(find.text('enero'), findsOneWidget);

    await _next(tester);
    final summary =
        tester.widget<ShareCard>(find.byType(ShareCard)).data as RecapCard;
    expect(summary.minutesQuality, MinutesQuality.approx);
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    final preview =
        tester
                .widget<ShareCardPreviewSheet>(
                  find.byType(ShareCardPreviewSheet),
                )
                .data
            as RecapCard;
    expect(preview.year, summary.year);
    expect(preview.sessions, summary.sessions);
    expect(preview.activeDays, summary.activeDays);
    expect(preview.longestStreak, summary.longestStreak);
    expect(preview.minutes, summary.minutes);
    expect(preview.minutesQuality, summary.minutesQuality);
    expect(preview.topTrackTitle, summary.topTrackTitle);
    final nameSwitch = find.widgetWithText(
      SwitchListTile,
      'Mostrar nombre de la meditación',
    );
    await tester.ensureVisible(nameSwitch);
    await tester.tap(nameSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(nameSwitch).value, isFalse);
    expect(
      find.descendant(
        of: find.byType(ShareCardPreviewSheet),
        matching: find.text('Respirar'),
      ),
      findsNothing,
    );
  });

  testWidgets('unknown durations and absent favorite leave five slides', (
    tester,
  ) async {
    await _open(
      tester,
      _recap(quality: RecapMinutesQuality.unknown, favorite: null),
    );
    expect(find.byType(LinearProgressIndicator), findsNWidgets(5));
    await _next(tester);
    expect(find.text('5 sesiones de práctica'), findsOneWidget);
    expect(find.text('Practicaste 4 días'), findsOneWidget);
    expect(find.textContaining('minuto'), findsNothing);
    await _next(tester, 2);
    expect(find.text('Tu mes más activo'), findsOneWidget);
    await _next(tester);
    expect(find.textContaining('minuto', findRichText: true), findsNothing);
    expect(find.textContaining(RegExp(r'\d{1,2}:\d{2}')), findsNothing);

    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardPreviewSheet), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.textContaining('minuto', findRichText: true), findsNothing);
  });

  testWidgets('holding a slide pauses its progress until release', (
    tester,
  ) async {
    await _open(tester, _recap(), autoAdvance: true);
    final progress = find.byType(LinearProgressIndicator).first;
    final point = tester.getCenter(find.byType(PageView));
    await tester.pump(const Duration(seconds: 1));
    final hold = await tester.startGesture(point);
    await tester.pump(const Duration(milliseconds: 600));
    final paused = tester.widget<LinearProgressIndicator>(progress).value!;
    await tester.pump(const Duration(seconds: 12));
    expect(tester.widget<LinearProgressIndicator>(progress).value, paused);
    expect(find.text('Tu año en Intronauts 2025'), findsOneWidget);

    await hold.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 7));
    await tester.pump();
    expect(find.text('Meditaste 7 (aprox.) minutos este año'), findsOneWidget);
  });

  testWidgets('account changes close the open preview and story', (
    tester,
  ) async {
    final changes = StreamController<void>.broadcast();
    addTearDown(changes.close);
    final manager = _StatsManager();
    when(() => manager.shareAccountChanges).thenAnswer((_) => changes.stream);
    var current = true;

    await _open(
      tester,
      _recap(),
      isCurrentAccount: () => current,
      manager: manager,
    );
    await _next(tester, 5);
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardPreviewSheet), findsOneWidget);

    current = false;
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardPreviewSheet), findsNothing);
    expect(find.byType(RecapStory), findsNothing);
    expect(find.text('Abrir'), findsOneWidget);
  });
}
