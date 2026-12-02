import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/utils/logger.dart';

/// Generación del estado social (CM-36, CM-48).
///
/// Todo proveedor social la observa, así que al subir se reconstruyen vacíos.
/// Además, cada respuesta asíncrona anota la generación con la que salió y se
/// descarta si cambió mientras tanto: perfil, listas, envíos, sondeos del
/// chat y latidos de las sesiones.
///
/// Sube en cuatro lugares: al forzar el cierre de sesión o recuperarla
/// (`auth_state_provider.dart`), cuando cambia la cuenta de `meProvider`, al
/// eliminar la cuenta (`AccountService.clearSocial`) y en «Salir de la
/// comunidad».
final socialGenerationProvider =
    NotifierProvider<SocialGenerationNotifier, int>(
      SocialGenerationNotifier.new,
    );

class SocialGenerationNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;

  /// Olvida todo lo social de esta cuenta en el teléfono: borra los envíos
  /// pendientes guardados y sube la generación. Los sondeos del chat y los
  /// latidos observan la generación y se detienen solos.
  Future<void> clearAll() async {
    try {
      await ref
          .read(sharedPreferencesProvider)
          .remove(SharedPreferenceConstants.socialPendingItems);
    } catch (e) {
      AppLogger.w('SOCIAL', 'Could not clear social preferences: $e');
    }
    if (ref.mounted) bump();
  }
}

/// Cuenta del servidor según `meProvider`; un cambio sube la generación.
/// Las pruebas la reemplazan para no levantar la autenticación real.
final socialAccountIdProvider = Provider<String?>((ref) {
  final id = ref.watch(meProvider).value?.id;
  return id == null || id.isEmpty ? null : id;
});

/// Hora actual para la comunidad social; las pruebas la reemplazan.
final socialClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

extension SocialGenerationRef on Ref {
  /// La generación vigente, para anotarla antes de una espera.
  int get socialGeneration => read(socialGenerationProvider);

  /// Si una respuesta que salió con [generation] todavía sirve.
  bool isSocialCurrent(int generation) =>
      mounted && read(socialGenerationProvider) == generation;
}
