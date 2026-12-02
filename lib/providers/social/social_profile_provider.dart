import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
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

  /// Sube con cada registro o cambio de nombre guardado. Una lectura de
  /// `GET /me` que salió antes no lo puede deshacer (CM-67).
  int _saves = 0;
  SocialProfile? _saved;

  /// Sube cada vez que «Mis preguntas» marca las respuestas como vistas. Una
  /// lectura que salió antes no vuelve a encender el punto (CM-83).
  int _answersSeen = 0;

  Timer? _muteEnds;

  @override
  Future<SocialProfile> build() async {
    ref.watch(socialGenerationProvider);
    // Otra cuenta en el mismo teléfono: nada de la anterior sigue vivo.
    ref.listen<String?>(socialAccountIdProvider, (previous, next) {
      if (previous != null && previous != next) {
        ref.read(socialGenerationProvider.notifier).bump();
      }
    });
    // Al volver a la app se revisa de nuevo, p. ej. si el silencio acabó.
    ref.listen<int>(appResumeCountProvider, (_, _) => refreshIfStale());
    ref.onDispose(() => _muteEnds?.cancel());
    _muteEnds?.cancel();
    _saved = null;
    final saves = _saves;
    final answersSeen = _answersSeen;
    _fetchedAt = ref.read(socialClockProvider)();
    final fetched = await ref.read(socialRepositoryProvider).fetchMe();
    final saved = _saved;
    var profile = saves != _saves && saved != null ? saved : fetched;
    if (answersSeen != _answersSeen) profile = profile.withAnswersSeen();
    _scheduleMuteEnd(profile);
    return profile;
  }

  /// Vuelve a pedir el perfil cuando vence el silencio, para que la
  /// redacción se active sin salir de la pantalla (CM-74).
  void _scheduleMuteEnd(SocialProfile profile) {
    _muteEnds?.cancel();
    _muteEnds = null;
    final until = profile.sanction?.until;
    if (!profile.isMuted || until == null) return;
    final wait = until.difference(ref.read(socialClockProvider)());
    if (wait.isNegative) return;
    _muteEnds = Timer(wait + const Duration(seconds: 1), () {
      if (ref.mounted) ref.invalidateSelf();
    });
  }

  /// `GET /questions?scope=mine` ya marcó las respuestas como vistas.
  void markAnswersSeen() {
    _answersSeen++;
    final current = state.value;
    if (current == null || current.answeredUnseen == 0) return;
    state = AsyncData(current.withAnswersSeen());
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
  /// Regresa `false` si la respuesta se descartó porque cambió la cuenta o
  /// se borró lo social mientras tanto.
  Future<bool> register({
    required String name,
    required bool acceptRules,
    String? entryCode,
  }) async {
    final generation = ref.socialGeneration;
    final profile = await ref
        .read(socialRepositoryProvider)
        .register(name: name, acceptRules: acceptRules, entryCode: entryCode);
    if (!ref.isSocialCurrent(generation)) return false;
    _saves++;
    _saved = profile;
    _fetchedAt = ref.read(socialClockProvider)();
    _scheduleMuteEnd(profile);
    state = AsyncData(profile);
    return true;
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
