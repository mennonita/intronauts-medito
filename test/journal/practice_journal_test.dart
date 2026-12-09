import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journal/practice_journal_models.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/journal/practice_journal_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/journal/practice_journal_repository.dart';
import 'package:medito/views/journal/practice_journal_screen.dart';

const _locale = Locale('es');
final _l10n = lookupAppLocalizations(_locale);

class _FakeJournalRepository implements PracticeJournalRepository {
  _FakeJournalRepository({
    List<PracticeJournalEntry>? initialEntries,
    PracticeJournalSummary? summary,
  }) : entries = List<PracticeJournalEntry>.of(initialEntries ?? const []),
       _summary = summary;

  final List<PracticeJournalEntry> entries;
  final PracticeJournalSummary? _summary;
  bool failLoad = false;
  Completer<List<PracticeJournalEntry>>? entriesCompleter;
  Completer<PracticeJournalEntry>? createCompleter;
  Completer<PracticeJournalEntry>? updateCompleter;
  final List<CreateJournalEntryInput> createdInputs = [];
  final List<({String id, UpdateJournalEntryInput input})> updatedInputs = [];

  @override
  Future<List<PracticeJournalEntry>> fetchEntries() async {
    if (entriesCompleter != null) return entriesCompleter!.future;
    if (failLoad) throw Exception('journal load error');
    return List<PracticeJournalEntry>.of(entries);
  }

  @override
  Future<PracticeJournalSummary> fetchSummary() async {
    return _summary ?? PracticeJournalSummary.derivedFromEntries(entries);
  }

  @override
  Future<PracticeJournalEntry> createEntry(
    CreateJournalEntryInput input,
  ) async {
    createdInputs.add(input);
    if (createCompleter != null) return createCompleter!.future;
    final created = PracticeJournalEntry(
      id: 'new-${createdInputs.length}',
      entryType: input.entryType,
      title: input.title,
      body: input.body,
      moodTag: input.moodTag,
      createdAt: DateTime.utc(2026, 12, 9, 8, 0),
    );
    entries.insert(0, created);
    return created;
  }

  @override
  Future<PracticeJournalEntry> updateEntry(
    String entryId,
    UpdateJournalEntryInput input,
  ) async {
    updatedInputs.add((id: entryId, input: input));
    if (updateCompleter != null) return updateCompleter!.future;
    final idx = entries.indexWhere((e) => e.id == entryId);
    final updated = entries[idx].copyWith(
      entryType: input.entryType,
      title: input.title,
      body: input.body,
      moodTag: input.moodTag,
      updatedAt: DateTime.utc(2026, 12, 9, 9, 0),
    );
    entries[idx] = updated;
    return updated;
  }
}

Widget _wrapJournal(_FakeJournalRepository repository) {
  return ProviderScope(
    overrides: [
      practiceJournalRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PracticeJournalScreen(),
    ),
  );
}

void main() {
  group('PracticeJournal models & privacy', () {
    test('toString never exposes sensitive body or title text', () {
      const secretBody = 'Sueño muy personal e íntimo';
      const secretTitle = 'Nota privada';
      const entry = PracticeJournalEntry(
        id: 'e-1',
        entryType: JournalEntryType.dream,
        title: secretTitle,
        body: secretBody,
      );
      const createInput = CreateJournalEntryInput(
        entryType: JournalEntryType.dream,
        title: secretTitle,
        body: secretBody,
      );

      expect(entry.toString(), isNot(contains(secretBody)));
      expect(entry.toString(), isNot(contains(secretTitle)));
      expect(createInput.toString(), isNot(contains(secretBody)));
      expect(createInput.toString(), isNot(contains(secretTitle)));
    });
  });

  group('PracticeJournalScreen', () {
    testWidgets('shows loading then empty state', (tester) async {
      final completer = Completer<List<PracticeJournalEntry>>();
      final repo = _FakeJournalRepository()..entriesCompleter = completer;

      await tester.pumpWidget(_wrapJournal(repo));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();

      expect(find.text(_l10n.journalEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.journalSummaryTotal(0)), findsOneWidget);
    });

    testWidgets('shows error state and retries cleanly', (tester) async {
      final repo = _FakeJournalRepository(
        initialEntries: [
          PracticeJournalEntry(
            id: 'e-1',
            entryType: JournalEntryType.practice,
            title: 'Sesión matutina',
            body: 'Respiración tranquila durante diez minutos.',
            createdAt: DateTime.utc(2026, 12, 8, 7, 30),
          ),
        ],
      )..failLoad = true;

      await tester.pumpWidget(_wrapJournal(repo));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.journalLoadError), findsOneWidget);

      repo.failLoad = false;
      await tester.tap(find.byKey(const ValueKey('journal_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Sesión matutina'), findsOneWidget);
      expect(find.text(_l10n.journalSummaryTotal(1)), findsOneWidget);
    });

    testWidgets('filters entries by type, creates dream entry, and edits entry', (
      tester,
    ) async {
      final repo = _FakeJournalRepository(
        initialEntries: [
          PracticeJournalEntry(
            id: 'e-1',
            entryType: JournalEntryType.practice,
            title: 'Práctica de atención',
            body: 'Mente serena al observar el aire.',
            createdAt: DateTime.utc(2026, 12, 8, 7, 30),
          ),
          PracticeJournalEntry(
            id: 'e-2',
            entryType: JournalEntryType.dream,
            title: 'Sueño lúcido',
            body: 'Montañas claras al amanecer.',
            createdAt: DateTime.utc(2026, 12, 7, 6, 0),
          ),
        ],
      );

      await tester.pumpWidget(_wrapJournal(repo));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.journalSummaryTotal(2)), findsOneWidget);
      expect(find.byKey(const ValueKey('journal_entry_e-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('journal_entry_e-2')), findsOneWidget);

      // Filter by dream
      await tester.tap(find.byKey(const ValueKey('journal_filter_dream')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('journal_entry_e-1')), findsNothing);
      expect(find.byKey(const ValueKey('journal_entry_e-2')), findsOneWidget);

      // Back to all
      await tester.tap(find.byKey(const ValueKey('journal_filter_all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('journal_entry_e-1')), findsOneWidget);

      // Create new reflection entry
      await tester.tap(find.byKey(const ValueKey('journal_new_entry_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l10n.journalEntryTypeReflection).last);
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('journal_editor_title_field')),
        'Gratitud nocturna',
      );
      await tester.enterText(
        find.byKey(const ValueKey('journal_editor_body_field')),
        'Agradecido por el silencio de la tarde.',
      );
      await tester.tap(find.byKey(const ValueKey('journal_editor_save_button')));
      await tester.pumpAndSettle();

      expect(repo.createdInputs, hasLength(1));
      expect(repo.createdInputs.first.entryType, JournalEntryType.reflection);
      expect(find.text('Gratitud nocturna'), findsOneWidget);
      expect(find.text(_l10n.journalSummaryTotal(3)), findsOneWidget);
      expect(find.text(_l10n.journalSavedToast), findsOneWidget);

      // Edit existing entry e-1
      await tester.tap(find.byKey(const ValueKey('journal_entry_e-1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('journal_editor_body_field')),
        'Mente serena y estable al cerrar la sesión.',
      );
      await tester.tap(find.byKey(const ValueKey('journal_editor_save_button')));
      await tester.pumpAndSettle();

      expect(repo.updatedInputs, hasLength(1));
      expect(repo.updatedInputs.first.id, 'e-1');
      expect(
        find.text('Mente serena y estable al cerrar la sesión.'),
        findsOneWidget,
      );
    });
  });

  group('PracticeJournalNotifier account isolation (AUTH-02)', () {
    test(
      'discards in-flight refresh, create, and update responses after switching account',
      () async {
        var activeUserId = 'user-a';
        const entryA = PracticeJournalEntry(
          id: 'a-1',
          entryType: JournalEntryType.practice,
          title: 'Diario A',
          body: 'Nota privada de cuenta A',
        );
        const entryB = PracticeJournalEntry(
          id: 'b-1',
          entryType: JournalEntryType.practice,
          title: 'Diario B',
          body: 'Nota privada de cuenta B',
        );

        final repo = _FakeJournalRepository(initialEntries: [entryA]);
        final container = ProviderContainer(
          overrides: [
            meProvider.overrideWith((_) async => MeModel(id: activeUserId)),
            practiceJournalRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(practiceJournalProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(meProvider.future);
        await container.read(practiceJournalProvider.future);

        // Start in-flight refresh, create, and update for Account A.
        final refreshGate = Completer<List<PracticeJournalEntry>>();
        final createGate = Completer<PracticeJournalEntry>();
        final updateGate = Completer<PracticeJournalEntry>();
        repo.entriesCompleter = refreshGate;
        repo.createCompleter = createGate;
        repo.updateCompleter = updateGate;

        final notifier = container.read(practiceJournalProvider.notifier);
        final refreshFuture = notifier.refresh();
        final createFuture = notifier.createEntry(
          const CreateJournalEntryInput(
            entryType: JournalEntryType.dream,
            title: 'Sueño A',
            body: 'Solo para cuenta A',
          ),
        );
        final updateFuture = notifier.updateEntry(
          'a-1',
          const UpdateJournalEntryInput(body: 'Actualización A'),
        );

        // Switch active account to Account B while A's requests are in flight.
        activeUserId = 'user-b';
        repo.entriesCompleter = null;
        repo.entries
          ..clear()
          ..add(entryB);
        container.invalidate(meProvider);
        await container.read(meProvider.future);
        final stateB = await container.read(practiceJournalProvider.future);
        expect(stateB.entries.map((e) => e.id), ['b-1']);

        // Complete Account A's stale requests after switching to Account B.
        refreshGate.complete([entryA]);
        createGate.complete(
          const PracticeJournalEntry(
            id: 'a-created',
            entryType: JournalEntryType.dream,
            title: 'Sueño A',
            body: 'Solo para cuenta A',
          ),
        );
        updateGate.complete(entryA.copyWith(body: 'Actualización A'));
        await Future.wait([refreshFuture, createFuture, updateFuture]);

        final afterState = container.read(practiceJournalProvider).value!;
        expect(afterState.entries.map((e) => e.id), ['b-1']);
        expect(afterState.summary.totalEntries, 1);
      },
    );
  });
}
