import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/live/social_groups_repository.dart';

Duration? _noRetry(int _, Object _) => null;

/// Mis grupos primero; dentro de cada bloque, el de actividad más reciente
/// arriba y, sin actividad, por nombre.
List<SocialGroup> sortSocialGroups(Iterable<SocialGroup> groups) {
  final sorted = groups.toList();
  sorted.sort((a, b) {
    if (a.joined != b.joined) return a.joined ? -1 : 1;
    final at = a.lastMessageAt;
    final bt = b.lastMessageAt;
    if (at != null && bt != null && at != bt) return bt.compareTo(at);
    if ((at == null) != (bt == null)) return at != null ? -1 : 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return sorted;
}

/// Lista de grupos de la comunidad con sus contadores de no leídos.
final socialGroupsProvider =
    AsyncNotifierProvider.autoDispose<SocialGroupsNotifier, List<SocialGroup>>(
      SocialGroupsNotifier.new,
      retry: _noRetry,
    );

class SocialGroupsNotifier extends AsyncNotifier<List<SocialGroup>> {
  SocialGroupsRepository get _repository =>
      ref.read(socialGroupsRepositoryProvider);

  @override
  Future<List<SocialGroup>> build() async {
    ref.watch(socialGenerationProvider);
    return sortSocialGroups(await _repository.fetchGroups());
  }

  /// Vuelve a pedir la lista sin borrar la que se ve. Si falla y ya había
  /// una, se conserva.
  Future<void> refresh() async {
    final generation = ref.socialGeneration;
    try {
      final groups = sortSocialGroups(await _repository.fetchGroups());
      if (!ref.isSocialCurrent(generation)) return;
      state = AsyncData(groups);
    } catch (e, stack) {
      if (!ref.isSocialCurrent(generation)) return;
      // Sin acceso la lista guardada deja de verse; un fallo pasajero la
      // conserva (CM-2C-11).
      if (!state.hasValue || isSocialAccessLost(e)) {
        state = AsyncError(e, stack);
      }
    }
  }

  void _patch(String groupId, SocialGroup Function(SocialGroup group) change) {
    // Tras un rechazo de acceso la lista vieja no se revive (CM-2C-11).
    if (state.hasError) return;
    final groups = state.value;
    if (groups == null) return;
    state = AsyncData(
      sortSocialGroups([
        for (final group in groups) group.id == groupId ? change(group) : group,
      ]),
    );
  }

  /// Entra a un grupo. Los rechazos (`invalid_code`, `not_allowed`, …) se
  /// lanzan para que la pantalla muestre su mensaje.
  Future<void> join(String groupId, {String? code}) async {
    final generation = ref.socialGeneration;
    await _repository.joinGroup(groupId, code: code);
    if (!ref.isSocialCurrent(generation)) return;
    _patch(
      groupId,
      (g) => g.joined
          ? g
          : g.copyWith(joined: true, memberCount: g.memberCount + 1),
    );
  }

  Future<void> leave(String groupId) async {
    final generation = ref.socialGeneration;
    await _repository.leaveGroup(groupId);
    if (!ref.isSocialCurrent(generation)) return;
    _patch(
      groupId,
      (g) => g.joined
          ? g.copyWith(
              joined: false,
              unreadCount: 0,
              memberCount: g.memberCount > 0 ? g.memberCount - 1 : 0,
            )
          : g,
    );
  }

  /// El chat avisa cuántos mensajes quedan sin leer.
  void setUnread(String groupId, int count) {
    final groups = state.value;
    if (groups == null) return;
    if (!groups.any((g) => g.id == groupId && g.unreadCount != count)) return;
    _patch(groupId, (g) => g.copyWith(unreadCount: count));
  }
}
