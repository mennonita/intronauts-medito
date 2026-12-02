import '../../models/timer/timer_bell_settings.dart';

/// Retraso máximo con el que todavía suena una campana opcional.
const kTimerOptionalCueMaxLateMs = 2000;

/// Consume las campanas cruzadas, incluso cuando están apagadas o llegan tarde.
class TimerBellSchedule {
  TimerBellSchedule(List<TimerBellCue> cues) : _cues = List.unmodifiable(cues);

  final List<TimerBellCue> _cues;
  int _next = 0;
  // Golpes de la campana de inicio que ya se cruzaron en esta sesión.
  int _startsDone = 0;

  void reset() {
    _next = 0;
    _startsDone = 0;
  }

  void seek(int positionMs) {
    reset();
    while (_next < _cues.length && _cues[_next].offsetMs <= positionMs) {
      _next++;
    }
  }

  /// Salto de una sesión sincronizada («Meditar juntos»): el audio se acomodó
  /// a la hora del grupo. A diferencia de [seek], la campana de inicio nunca
  /// se pierde ni se repite: un golpe que ya sonó se salta siempre; uno que no
  /// ha sonado queda pendiente aunque el salto caiga después de él. Las demás
  /// se consumen cuando quedaron atrás.
  void align(int positionMs) {
    _next = 0;
    var starts = 0;
    while (_next < _cues.length) {
      final cue = _cues[_next];
      if (cue.kind == TimerBellKind.start) {
        if (starts >= _startsDone) break;
        starts++;
      } else if (cue.offsetMs > positionMs) {
        break;
      }
      _next++;
    }
  }

  /// Devuelve, de la más antigua a la más nueva, las campanas que deben sonar.
  /// Inicio, cambio de parte y cierre suenan aunque lleguen tarde; de los
  /// intervalos, campanas al azar y avisos hablados solo suena el más reciente
  /// y únicamente si lleva menos de [kTimerOptionalCueMaxLateMs] de retraso.
  /// Todas las campanas cruzadas quedan consumidas. Quien las toca debe
  /// tocarlas una tras otra, sin cortar una campana que ya suena.
  List<TimerBellCue> update(int positionMs, {required bool enabled}) {
    final mandatory = <TimerBellCue>[];
    TimerBellCue? optional;
    while (_next < _cues.length && _cues[_next].offsetMs <= positionMs) {
      final cue = _cues[_next++];
      if (cue.kind == TimerBellKind.start) _startsDone++;
      if (!enabled) continue;
      if (isMandatoryTimerBell(cue.kind)) {
        mandatory.add(cue);
      } else {
        optional = cue;
      }
    }
    final latest = optional;
    if (latest != null &&
        positionMs - latest.offsetMs < kTimerOptionalCueMaxLateMs) {
      // La lista ya está ordenada; se inserta en su lugar por tiempo.
      final index = mandatory.indexWhere(
        (cue) => cue.offsetMs > latest.offsetMs,
      );
      mandatory.insert(index < 0 ? mandatory.length : index, latest);
    }
    return mandatory;
  }
}
