import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/bardo/bardo_repository.dart';
import 'package:medito/utils/bardo_cycle.dart';

/// Reloj inyectable (en UTC) para calcular etapas del Bardo de forma determinista.
final bardoClockProvider = Provider<DateTime Function()>(
  (_) => () => DateTime.now().toUtc(),
);

/// Lista de plegarias del Bardo con dedicación optimista de 1 toque.
final bardoEntriesProvider =
    AsyncNotifierProvider<BardoEntriesNotifier, List<BardoEntry>>(
      BardoEntriesNotifier.new,
      retry: (_, _) => null,
    );

class BardoEntriesNotifier extends AsyncNotifier<List<BardoEntry>> {
  int _accountGeneration = 0;
  final Map<String, Object> _dedicatingTokens = <String, Object>{};

  bool _isStale(int generation, String? expectedUserId) =>
      !ref.mounted ||
      generation != _accountGeneration ||
      ref.read(meProvider).value?.id != expectedUserId;

  @override
  Future<List<BardoEntry>> build() async {
    // Vincula la lista de Bardo a la cuenta activa y su estado de sangha para
    // descartar entradas previas al cambiar de cuenta o quedar pausada.
    final me = ref.watch(meProvider).value;
    final sanghaAccess = ref.watch(sanghaAccessProvider);
    _accountGeneration++;
    _dedicatingTokens.clear();
    if (sanghaAccess?.isPaused == true) {
      return const <BardoEntry>[];
    }
    final _ = me?.id;
    final repository = ref.watch(bardoRepositoryProvider);
    final now = ref.read(bardoClockProvider)();
    return repository.fetchEntries(now: now);
  }

  /// Vuelve a cargar las plegarias desde el servidor.
  Future<void> refresh() async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final repository = ref.read(bardoRepositoryProvider);
    final now = ref.read(bardoClockProvider)();
    final entries = await repository.fetchEntries(now: now);
    if (_isStale(generation, userId)) return;
    state = AsyncData(entries);
  }

  /// Valida localmente con `computeBardoStage` y publica una nueva plegaria.
  Future<BardoEntry> createEntry(CreateBardoEntryInput input) async {
    final now = ref.read(bardoClockProvider)();
    final validation = computeBardoStage(
      deathDate: input.deathDate,
      deathTime: input.deathTime,
      timezone: input.timezone,
      now: now,
    );
    if (validation is BardoStageError) {
      throw ArgumentError('${validation.reason.wire}: ${validation.message}');
    }

    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final created = await ref
        .read(bardoRepositoryProvider)
        .createEntry(input, now: now);
    if (_isStale(generation, userId)) return created;

    final current = state.value ?? const <BardoEntry>[];
    final next = <BardoEntry>[
      created,
      ...current.where((item) => item.id != created.id),
    ];
    state = AsyncData(next);
    return created;
  }

  /// Actualiza una plegaria existente mediante `PATCH /medito/v1/bardo/:id`.
  Future<BardoEntry> updateEntry(
    String entryId,
    UpdateBardoEntryInput input,
  ) async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final now = ref.read(bardoClockProvider)();
    final updated = await ref
        .read(bardoRepositoryProvider)
        .updateEntry(entryId, input, now: now);
    if (_isStale(generation, userId)) return updated;

    final current = state.value ?? const <BardoEntry>[];
    final next = current
        .map((item) => item.id == entryId ? updated : item)
        .toList();
    state = AsyncData(next);
    return updated;
  }

  /// Dedica mérito con actualización optimista en 1 toque e idempotencia por [sessionId].
  Future<void> dedicateMerit(
    String entryId, {
    String? sessionId,
    String? note,
  }) async {
    if (_dedicatingTokens.containsKey(entryId)) return;

    final previous = state.value;
    if (previous == null) return;

    final index = previous.indexWhere((item) => item.id == entryId);
    if (index == -1) return;

    final original = previous[index];
    if (original.userDedicated) return;

    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final token = Object();
    _dedicatingTokens[entryId] = token;
    final optimistic = original.copyWith(
      meritCount: original.meritCount + 1,
      userDedicated: true,
    );
    final optimisticList = List<BardoEntry>.of(previous)..[index] = optimistic;
    state = AsyncData(optimisticList);

    try {
      final now = ref.read(bardoClockProvider)();
      final result = await ref
          .read(bardoRepositoryProvider)
          .dedicateMerit(
            entryId: entryId,
            sessionId: sessionId,
            note: note,
            now: now,
          );
      if (_isStale(generation, userId)) return;

      final current = state.value ?? optimisticList;
      final reconciled = current.map((item) {
        if (item.id != entryId) return item;
        if (result.entry != null) {
          return result.entry!.copyWith(
            userDedicated: result.userDedicated || result.entry!.userDedicated,
          );
        }
        return item.copyWith(
          meritCount: result.meritCount ?? item.meritCount,
          userDedicated: result.userDedicated,
        );
      }).toList();
      state = AsyncData(reconciled);
    } catch (_) {
      if (!_isStale(generation, userId)) {
        final current = state.value;
        if (current != null) {
          final rolledBack = current
              .map((item) => item.id == entryId ? original : item)
              .toList();
          state = AsyncData(rolledBack);
        }
      }
      rethrow;
    } finally {
      if (identical(_dedicatingTokens[entryId], token)) {
        _dedicatingTokens.remove(entryId);
      }
    }
  }
}
