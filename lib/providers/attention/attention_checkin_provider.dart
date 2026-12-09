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
  @override
  Future<List<AttentionCheckin>> build() async {
    // Vincula los chequeos privados a la cuenta activa para limpiar al cambiar o borrar cuenta.
    ref.watch(meProvider.select((state) => state.value?.id));
    final repository = ref.watch(attentionCheckinRepositoryProvider);
    return repository.fetchCheckins();
  }

  Future<void> refresh() async {
    final repository = ref.read(attentionCheckinRepositoryProvider);
    final items = await repository.fetchCheckins();
    if (!ref.mounted) return;
    state = AsyncData(items);
  }

  Future<AttentionCheckin> submitCheckin({
    required int clarityLevel,
    String? note,
  }) async {
    final created = await ref
        .read(attentionCheckinRepositoryProvider)
        .recordCheckin(
          CreateAttentionCheckinInput(clarityLevel: clarityLevel, note: note),
        );
    if (!ref.mounted) return created;

    final current = state.value ?? const <AttentionCheckin>[];
    final next = <AttentionCheckin>[
      created,
      ...current.where((item) => item.id != created.id),
    ];
    state = AsyncData(next);
    return created;
  }
}
