import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/journal/practice_journal_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/journal/practice_journal_repository.dart';

/// Active entry-type filter for the practice journal (`null` means all entries).
final journalTypeFilterProvider =
    NotifierProvider<JournalTypeFilterNotifier, JournalEntryType?>(
      JournalTypeFilterNotifier.new,
    );

class JournalTypeFilterNotifier extends Notifier<JournalEntryType?> {
  @override
  JournalEntryType? build() => null;

  void select(JournalEntryType? type) {
    state = type;
  }
}

/// Manages private practice & dream journal entries and summary counts.
final practiceJournalProvider =
    AsyncNotifierProvider<PracticeJournalNotifier, PracticeJournalState>(
      PracticeJournalNotifier.new,
      retry: (_, _) => null,
    );

class PracticeJournalNotifier extends AsyncNotifier<PracticeJournalState> {
  int _accountGeneration = 0;

  bool _isStale(int generation, String? expectedUserId) =>
      !ref.mounted ||
      generation != _accountGeneration ||
      ref.read(meProvider).value?.id != expectedUserId;

  @override
  Future<PracticeJournalState> build() async {
    // Vincula el caché privado del diario a la cuenta activa para limpiar al cambiar o borrar cuenta.
    final userId = ref.watch(meProvider.select((state) => state.value?.id));
    final generation = ++_accountGeneration;
    final repository = ref.watch(practiceJournalRepositoryProvider);
    return _loadState(repository, generation: generation, userId: userId);
  }

  Future<PracticeJournalState> _loadState(
    PracticeJournalRepository repository, {
    required int generation,
    required String? userId,
  }) async {
    final entries = await repository.fetchEntries();
    if (_isStale(generation, userId)) {
      return PracticeJournalState(
        entries: const <PracticeJournalEntry>[],
        summary: PracticeJournalSummary.derivedFromEntries(
          const <PracticeJournalEntry>[],
        ),
      );
    }
    PracticeJournalSummary summary;
    try {
      summary = await repository.fetchSummary();
    } catch (_) {
      summary = PracticeJournalSummary.derivedFromEntries(entries);
    }
    return PracticeJournalState(entries: entries, summary: summary);
  }

  Future<void> refresh() async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final repository = ref.read(practiceJournalRepositoryProvider);
    final next = await _loadState(
      repository,
      generation: generation,
      userId: userId,
    );
    if (_isStale(generation, userId)) return;
    state = AsyncData(next);
  }

  Future<PracticeJournalEntry> createEntry(
    CreateJournalEntryInput input,
  ) async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final created = await ref
        .read(practiceJournalRepositoryProvider)
        .createEntry(input);
    if (_isStale(generation, userId)) return created;

    final current = state.value;
    final currentEntries = current?.entries ?? const <PracticeJournalEntry>[];
    final nextEntries = <PracticeJournalEntry>[
      created,
      ...currentEntries.where((entry) => entry.id != created.id),
    ];
    final currentSummary =
        current?.summary ??
        PracticeJournalSummary.derivedFromEntries(currentEntries);
    final nextSummary = currentSummary.copyWith(
      totalEntries: currentSummary.totalEntries + 1,
      entriesLast7Days: currentSummary.entriesLast7Days + 1,
      lastEntryAt: created.createdAt ?? DateTime.now().toUtc(),
    );

    state = AsyncData(
      PracticeJournalState(entries: nextEntries, summary: nextSummary),
    );
    return created;
  }

  Future<PracticeJournalEntry> updateEntry(
    String entryId,
    UpdateJournalEntryInput input,
  ) async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final updated = await ref
        .read(practiceJournalRepositoryProvider)
        .updateEntry(entryId, input);
    if (_isStale(generation, userId)) return updated;

    final current = state.value;
    if (current != null) {
      final nextEntries = current.entries
          .map((entry) => entry.id == entryId ? updated : entry)
          .toList();
      state = AsyncData(current.copyWith(entries: nextEntries));
    }
    return updated;
  }
}
