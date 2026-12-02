import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/social_repository.dart';

/// Lo más seguido que la entrada de Explorar vuelve a preguntar `GET /me`.
const kSocialBadgeRefreshInterval = Duration(seconds: 60);

/// Perfil de comunidad (`GET /community/me`). Lo usan la puerta del nombre,
/// el centro de comunidad y el punto de la entrada en Explorar.
final socialProfileProvider =
    AsyncNotifierProvider<SocialProfileNotifier, SocialProfile>(
      SocialProfileNotifier.new,
      retry: (_, _) => null,
    );

class SocialProfileNotifier extends AsyncNotifier<SocialProfile> {
  DateTime? _fetchedAt;

  @override
  Future<SocialProfile> build() async {
    ref.watch(socialGenerationProvider);
    // Otra cuenta en el mismo teléfono: nada de la anterior sigue vivo.
    ref.listen<String?>(socialAccountIdProvider, (previous, next) {
      if (previous != null && previous != next) {
        ref.read(socialGenerationProvider.notifier).bump();
      }
    });
    _fetchedAt = ref.read(socialClockProvider)();
    return ref.read(socialRepositoryProvider).fetchMe();
  }

  /// Vuelve a preguntar si la última respuesta tiene más de 60 s.
  void refreshIfStale() {
    final now = ref.read(socialClockProvider)();
    final last = _fetchedAt;
    if (last != null &&
        now.difference(last) < kSocialBadgeRefreshInterval &&
        !state.hasError) {
      return;
    }
    ref.invalidateSelf();
  }

  /// Registra o cambia el nombre. Los rechazos (`name_invalid`,
  /// `invalid_code`, …) llegan como `ApiRejectedError` a la pantalla.
  Future<void> register({
    required String name,
    required bool acceptRules,
    String? entryCode,
  }) async {
    final generation = ref.socialGeneration;
    final profile = await ref
        .read(socialRepositoryProvider)
        .register(name: name, acceptRules: acceptRules, entryCode: entryCode);
    if (!ref.isSocialCurrent(generation)) return;
    _fetchedAt = ref.read(socialClockProvider)();
    state = AsyncData(profile);
  }

  /// «Salir de la comunidad»: el servidor borra lo que escribí y el teléfono
  /// olvida todo lo social de esta cuenta.
  Future<void> leave() async {
    final generation = ref.socialGeneration;
    await ref.read(socialRepositoryProvider).leave();
    if (!ref.isSocialCurrent(generation)) return;
    await ref.read(socialGenerationProvider.notifier).clearAll();
  }
}
