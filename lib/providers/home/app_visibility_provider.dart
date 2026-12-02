import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/utils/logger.dart';

/// Índice de la pestaña Inicio en la barra principal.
const kHomeTabIndex = 0;

/// Pestaña principal que se ve ahora (Inicio = 0, Explorar = 1, …).
/// La escribe la barra de navegación; otros proveedores la escuchan para
/// saber cuándo Inicio vuelve a estar a la vista.
final mainTabIndexProvider = NotifierProvider<MainTabIndexNotifier, int>(
  MainTabIndexNotifier.new,
);

class MainTabIndexNotifier extends Notifier<int> {
  @override
  int build() => kHomeTabIndex;

  void select(int index) {
    if (state != index) state = index;
  }
}

/// Cuenta las veces que la app volvió al frente desde segundo plano.
/// Escuchar sus cambios sirve para refrescar datos al regresar.
final appResumeCountProvider = NotifierProvider<AppResumeCountNotifier, int>(
  AppResumeCountNotifier.new,
);

class AppResumeCountNotifier extends Notifier<int> {
  @override
  int build() {
    try {
      final listener = AppLifecycleListener(onResume: markResumed);
      ref.onDispose(listener.dispose);
    } catch (e) {
      // Sin el enlace de Flutter (pruebas de lógica pura) no hay ciclo de vida.
      AppLogger.d('APP', 'Lifecycle listener unavailable: $e');
    }
    return 0;
  }

  void markResumed() => state = state + 1;
}
