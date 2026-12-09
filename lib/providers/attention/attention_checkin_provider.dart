import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/attention/attention_checkin_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/attention/attention_checkin_repository.dart';

/// Recent attention check-ins (signals) with quick recording and refresh.
final attentionCheckinsProvider =
    AsyncNotifierProvider<AttentionCheckinsNotifier, List<AttentionCheckin>>(
      AttentionCheckinsNotifier.new,
      retry: (_, _) => null,
    );

class AttentionCheckinsNotifier extends AsyncNotifier<List<AttentionCheckin>> {
  int _accountGeneration = 0;

  bool _isStale(int generation, String? expectedUserId) =>
      !ref.mounted ||
      generation != _accountGeneration ||
      ref.read(meProvider).value?.id != expectedUserId;

  @override
  Future<List<AttentionCheckin>> build() async {
    // Vincula los chequeos privados a la cuenta activa para limpiar al cambiar o borrar cuenta.
    ref.watch(meProvider.select((state) => state.value?.id));
    _accountGeneration++;
    final repository = ref.watch(attentionCheckinRepositoryProvider);
    return repository.fetchCheckins();
  }

  Future<void> refresh() async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final repository = ref.read(attentionCheckinRepositoryProvider);
    final items = await repository.fetchCheckins();
    if (_isStale(generation, userId)) return;
    state = AsyncData(items);
  }

  Future<AttentionCheckin> submitCheckin({
    required int clarityLevel,
    String? note,
  }) async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id;
    final created = await ref
        .read(attentionCheckinRepositoryProvider)
        .recordCheckin(
          CreateAttentionCheckinInput(clarityLevel: clarityLevel, note: note),
        );
    if (_isStale(generation, userId)) return created;

    final current = state.value ?? const <AttentionCheckin>[];
    final next = <AttentionCheckin>[
      created,
      ...current.where((item) => item.id != created.id),
    ];
    state = AsyncData(next);
    return created;
  }
}
