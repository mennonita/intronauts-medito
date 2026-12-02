import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/share/share_account.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:medito/views/share/milestone_celebration.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('celebra una vez, abre la vista previa y verifica la cuenta', (
    tester,
  ) async {
    final manager = StatsManager()..resetForTesting();
    addTearDown(manager.resetForTesting);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = MilestoneStore(prefs);
    var account = ShareAccount(accountKey: 'other');
    final shown = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => shown.add(
                showMilestoneCelebration(
                  context,
                  milestones: [
                    (
                      id: 'journey-first',
                      data: const JourneyCard(journeyTitle: 'Primeros pasos'),
                    ),
                  ],
                  store: store,
                  account: account,
                ),
              ),
              child: const Icon(Icons.auto_awesome),
            ),
          ),
        ),
      ),
    );
    Future<void> trigger() async {
      await tester.tap(find.byIcon(Icons.auto_awesome));
      await tester.pumpAndSettle();
    }

    await trigger();
    expect(shown, [false]);
    expect(store.read('other'), isEmpty);

    account = ShareAccount();
    await trigger();
    expect(shown, [false, true]);
    expect(store.read('anon'), {'journey-first'});
    expect(find.text('Terminaste «Primeros pasos»'), findsOneWidget);
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardPreviewSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(ShareCardPreviewSheet))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();

    await trigger();
    expect(shown, [false, true, false]);
  });
}
