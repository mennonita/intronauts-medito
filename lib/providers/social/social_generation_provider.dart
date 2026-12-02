import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// Olvida todo lo social en el teléfono: sube la generación y borra los
  /// envíos pendientes guardados. Los sondeos del chat y los latidos
  /// observan la generación y se detienen solos.
  ///
  /// La generación sube antes de la primera espera (CM-65): un envío que
  /// falle mientras se borra ya es de la generación anterior y no vuelve a
  /// guardar su texto. Lanza [StateError] si el teléfono no confirma el
  /// borrado.
  Future<void> clearAll() async {
    bump();
    final SharedPreferences prefs;
    try {
      prefs = ref.read(sharedPreferencesProvider);
    } catch (e) {
      AppLogger.w('SOCIAL', 'Social preferences unavailable: $e');
      return;
    }
    const key = SharedPreferenceConstants.socialPendingItems;
    // Va en la fila de escrituras de los pendientes: lo que ya se estaba
    // guardando termina antes, y lo que cuenta es la respuesta del disco.
    // `containsKey` no sirve: la copia en memoria se borra aunque el disco
    // falle (CM-77).
    await ref.read(socialPendingStorageProvider).run(() async {
      for (var attempt = 0; attempt < 2; attempt++) {
        if (await prefs.remove(key)) return;
      }
      throw StateError('Could not clear social pending items');
    });
  }
}

/// Fila de escrituras de los envíos pendientes en el teléfono: una detrás de
/// otra, para que el borrado de [SocialGenerationNotifier.clearAll] no se
/// cruce con un guardado (CM-77). No observa la generación.
final socialPendingStorageProvider = Provider<SocialPendingStorage>(
  (ref) => SocialPendingStorage(),
);

class SocialPendingStorage {
  Future<void> _tail = Future<void>.value();
  int _inFlight = 0;

  /// Corre [write] cuando terminan las escrituras anteriores. Si no hay
  /// ninguna, empieza en el acto: la copia en memoria de SharedPreferences
  /// queda al día antes de regresar.
  Future<T> run<T>(Future<T> Function() write) {
    final result = _inFlight == 0 ? write() : _tail.then((_) => write());
    _inFlight++;
    _tail = result.then<void>(
      (_) => _inFlight--,
      onError: (Object _) => _inFlight--,
    );
    return result;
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
