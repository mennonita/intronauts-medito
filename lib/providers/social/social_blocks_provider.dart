import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/social_repository.dart';

/// Sube cada vez que bloqueo o desbloqueo a alguien (CM-16, CM-35).
///
/// El muro, las intenciones, las preguntas y los comentarios la observan y se
/// recargan. El controlador del chat de cada grupo abierto también debe
/// escucharla y, al cambiar, descartar su historial local y recargar la
/// última página.
final socialBlockEpochProvider =
    NotifierProvider<SocialBlockEpochNotifier, int>(
      SocialBlockEpochNotifier.new,
    );

class SocialBlockEpochNotifier extends Notifier<int> {
  @override
  int build() {
    ref.watch(socialGenerationProvider);
    return 0;
  }

  void bump() => state++;
}

/// Personas que bloqueé, para «Mi perfil de comunidad».
final socialBlocksProvider = FutureProvider.autoDispose<List<BlockedMember>>((
  ref,
) {
  ref.watch(socialGenerationProvider);
  ref.watch(socialBlockEpochProvider);
  return ref.watch(socialRepositoryProvider).fetchBlocks();
}, retry: (_, _) => null);
