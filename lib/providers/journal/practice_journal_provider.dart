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
  @override
  Future<PracticeJournalState> build() async {
    // Vincula el caché privado del diario a la cuenta activa para limpiar al cambiar o borrar cuenta.
    ref.watch(meProvider.select((state) => state.value?.id));
    final repository = ref.watch(practiceJournalRepositoryProvider);
    return _loadState(repository);
  }

  Future<PracticeJournalState> _loadState(
    PracticeJournalRepository repository,
  ) async {
    final entries = await repository.fetchEntries();
    PracticeJournalSummary summary;
    try {
      summary = await repository.fetchSummary();
    } catch (_) {
      summary = PracticeJournalSummary.derivedFromEntries(entries);
    }
    return PracticeJournalState(entries: entries, summary: summary);
  }

  Future<void> refresh() async {
    final repository = ref.read(practiceJournalRepositoryProvider);
    final next = await _loadState(repository);
    if (!ref.mounted) return;
    state = AsyncData(next);
  }

  Future<PracticeJournalEntry> createEntry(
    CreateJournalEntryInput input,
  ) async {
    final created = await ref
        .read(practiceJournalRepositoryProvider)
        .createEntry(input);
    if (!ref.mounted) return created;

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
    final updated = await ref
        .read(practiceJournalRepositoryProvider)
        .updateEntry(entryId, input);
    if (!ref.mounted) return updated;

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
