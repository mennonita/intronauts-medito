import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/social/live/social_group_models.dart';
import '../../../models/social/live/social_session_models.dart';
import '../../../repositories/social/live/social_sessions_repository.dart';
import '../social_generation_provider.dart';

/// Sesiones de «Meditar juntos» (`GET /community/sessions`). La lista vive
/// solo en memoria y se vuelve a pedir al cambiar de cuenta.
final socialSessionsProvider =
    AsyncNotifierProvider<SocialSessionsNotifier, List<SocialSession>>(
      SocialSessionsNotifier.new,
      retry: (_, _) => null,
    );

class SocialSessionsNotifier extends AsyncNotifier<List<SocialSession>> {
  @override
  Future<List<SocialSession>> build() {
    ref.watch(socialGenerationProvider);
    return ref.read(socialSessionsRepositoryProvider).fetchSessions();
  }

  /// Vuelve a pedir la lista sin borrar la que ya se ve. Un fallo deja la
  /// lista anterior; una respuesta de otra cuenta se descarta.
  Future<void> refresh() async {
    final generation = ref.socialGeneration;
    try {
      final sessions = await ref
          .read(socialSessionsRepositoryProvider)
          .fetchSessions();
      if (!ref.isSocialCurrent(generation)) return;
      state = AsyncData(sessions);
    } catch (error, stack) {
      if (!ref.isSocialCurrent(generation)) return;
      // Sin acceso la lista guardada deja de verse; un fallo pasajero la
      // conserva (CM-2C-11).
      if (!state.hasValue || isSocialAccessLost(error)) {
        state = AsyncError(error, stack);
      }
    }
  }
}
