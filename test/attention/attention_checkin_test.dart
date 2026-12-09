import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/attention/attention_checkin_models.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/attention/attention_checkin_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/attention/attention_checkin_repository.dart';
import 'package:medito/views/attention/attention_checkin_screen.dart';

const _locale = Locale('es');
final _l10n = lookupAppLocalizations(_locale);

class _FakeAttentionRepository implements AttentionCheckinRepository {
  _FakeAttentionRepository({List<AttentionCheckin>? initial})
    : checkins = List<AttentionCheckin>.of(initial ?? const []);

  final List<AttentionCheckin> checkins;
  bool failLoad = false;
  Completer<List<AttentionCheckin>>? loadCompleter;
  Completer<AttentionCheckin>? recordCompleter;
  final List<CreateAttentionCheckinInput> recordedInputs = [];

  @override
  Future<List<AttentionCheckin>> fetchCheckins() async {
    if (loadCompleter != null) return loadCompleter!.future;
    if (failLoad) throw Exception('attention load error');
    return List<AttentionCheckin>.of(checkins);
  }

  @override
  Future<AttentionCheckin> recordCheckin(
    CreateAttentionCheckinInput input,
  ) async {
    recordedInputs.add(input);
    if (recordCompleter != null) return recordCompleter!.future;
    final created = AttentionCheckin(
      id: 'c-${recordedInputs.length}',
      clarityLevel: input.clarityLevel,
      note: input.note,
      recordedAt: DateTime.utc(2026, 12, 9, 10, 15),
    );
    checkins.insert(0, created);
    return created;
  }
}

Widget _wrapAttention(_FakeAttentionRepository repository) {
  return ProviderScope(
    overrides: [
      attentionCheckinRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const AttentionCheckinScreen(),
    ),
  );
}

void main() {
  group('AttentionCheckin models & privacy', () {
    test('parses checkins, clamps clarity level, and hides note in toString', () {
      const secretNote = 'Inquietud personal antes de meditar';
      final list = AttentionCheckin.listFromJson([
        {
          'id': 'c-1',
          'clarityLevel': 5,
          'note': secretNote,
          'recordedAt': '2026-12-09T09:00:00Z',
        },
        {
          'id': 'c-2',
          'clarityLevel': 1,
          'recordedAt': '2026-12-09T11:00:00Z',
        },
      ]);

      expect(list.map((c) => c.id), ['c-2', 'c-1']);
      expect(list.last.clarityLevel, 3);
      expect(list.last.toString(), isNot(contains(secretNote)));
    });
  });

  group('AttentionCheckinScreen', () {
    testWidgets('shows loading then empty history', (tester) async {
      final completer = Completer<List<AttentionCheckin>>();
      final repo = _FakeAttentionRepository()..loadCompleter = completer;

      await tester.pumpWidget(_wrapAttention(repo));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();

      expect(find.text(_l10n.attentionPrompt), findsOneWidget);
      expect(find.text(_l10n.attentionHistoryEmpty), findsOneWidget);
    });

    testWidgets('shows error state and retries cleanly', (tester) async {
      final repo = _FakeAttentionRepository(
        initial: [
          AttentionCheckin(
            id: 'c-existing',
            clarityLevel: 2,
            note: 'Respiración estable',
            recordedAt: DateTime.utc(2026, 12, 8, 12, 0),
          ),
        ],
      )..failLoad = true;

      await tester.pumpWidget(_wrapAttention(repo));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.attentionLoadError), findsOneWidget);

      repo.failLoad = false;
      await tester.tap(find.byKey(const ValueKey('attention_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Respiración estable'), findsOneWidget);
    });

    testWidgets('submits clarity level and note and renders in history', (
      tester,
    ) async {
      final repo = _FakeAttentionRepository(initial: const []);

      await tester.pumpWidget(_wrapAttention(repo));
      await tester.pumpAndSettle();

      // Submit button disabled before selecting clarity level
      final submitButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('attention_submit_button')),
      );
      expect(submitButton.onPressed, isNull);

      // Select clarity level 3 ("Muy clara") + add note
      await tester.tap(find.byKey(const ValueKey('attention_level_3')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('attention_note_field')),
        'Presencia clara y tranquila',
      );
      await tester.tap(find.byKey(const ValueKey('attention_submit_button')));
      await tester.pumpAndSettle();

      expect(repo.recordedInputs, hasLength(1));
      expect(repo.recordedInputs.first.clarityLevel, 3);
      expect(repo.recordedInputs.first.note, 'Presencia clara y tranquila');
      expect(find.text(_l10n.attentionSubmittedToast), findsOneWidget);
      expect(find.text('Presencia clara y tranquila'), findsOneWidget);
      expect(find.byKey(const ValueKey('attention_checkin_c-1')), findsOneWidget);
    });
  });

  group('AttentionCheckinsNotifier account isolation (AUTH-02)', () {
    test(
      'discards in-flight refresh and submit responses after switching account',
      () async {
        var activeUserId = 'user-a';
        final checkinA = AttentionCheckin(
          id: 'a-1',
          clarityLevel: 2,
          note: 'Cuenta A',
          recordedAt: DateTime.utc(2026, 12, 9, 8, 0),
        );
        final checkinB = AttentionCheckin(
          id: 'b-1',
          clarityLevel: 3,
          note: 'Cuenta B',
          recordedAt: DateTime.utc(2026, 12, 9, 9, 0),
        );

        final repo = _FakeAttentionRepository(initial: [checkinA]);
        final container = ProviderContainer(
          overrides: [
            meProvider.overrideWith((_) async => MeModel(id: activeUserId)),
            attentionCheckinRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(attentionCheckinsProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(meProvider.future);
        await container.read(attentionCheckinsProvider.future);

        final refreshGate = Completer<List<AttentionCheckin>>();
        final submitGate = Completer<AttentionCheckin>();
        repo.loadCompleter = refreshGate;
        repo.recordCompleter = submitGate;

        final notifier = container.read(attentionCheckinsProvider.notifier);
        final refreshFuture = notifier.refresh();
        final submitFuture = notifier.submitCheckin(
          clarityLevel: 1,
          note: 'Solo cuenta A',
        );

        activeUserId = 'user-b';
        repo.loadCompleter = null;
        repo.checkins
          ..clear()
          ..add(checkinB);
        container.invalidate(meProvider);
        await container.read(meProvider.future);
        final listB = await container.read(attentionCheckinsProvider.future);
        expect(listB.map((c) => c.id), ['b-1']);

        refreshGate.complete([checkinA]);
        submitGate.complete(
          AttentionCheckin(
            id: 'a-submitted',
            clarityLevel: 1,
            note: 'Solo cuenta A',
            recordedAt: DateTime.utc(2026, 12, 9, 10, 0),
          ),
        );
        await Future.wait([refreshFuture, submitFuture]);

        final after = container.read(attentionCheckinsProvider).value!;
        expect(after.map((c) => c.id), ['b-1']);
      },
    );
  });
}
