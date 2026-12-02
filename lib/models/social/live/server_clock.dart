/// Hora del servidor sin usar la hora del teléfono (CM-41).
///
/// Cada respuesta que trae `serverNow` es una muestra: se guarda cuánto tardó
/// el viaje y la diferencia contra un reloj que solo avanza. Se usa la muestra
/// de viaje más corto entre las últimas cinco. Al volver la app al frente las
/// muestras viejas se descartan, porque ese reloj pudo detenerse mientras la
/// app dormía.
class ServerClock {
  ServerClock({int Function()? monotonicMs})
    : _monotonic = monotonicMs ?? _defaultMonotonic;

  static const maxSamples = 5;

  static final _stopwatch = Stopwatch()..start();
  static int _defaultMonotonic() => _stopwatch.elapsedMilliseconds;

  final int Function() _monotonic;
  final _samples = <({int roundTripMs, int offsetMs})>[];
  int _epoch = 0;

  /// Sube cada vez que se descartan las muestras. Una petición anota la
  /// época al salir; si al volver ya es otra, su muestra no se usa porque
  /// mezcla tiempos de antes y después de la pausa (CM-2C-08).
  int get epoch => _epoch;

  /// Reloj que solo avanza; no es una hora, sirve para medir intervalos.
  int monotonicMs() => _monotonic();

  bool get hasSample => _samples.isNotEmpty;

  /// Registra una respuesta: [sentMs] y [receivedMs] vienen de [monotonicMs].
  /// [epoch] es la [epoch] de cuando salió la petición.
  void addSample({
    required int sentMs,
    required int receivedMs,
    required int serverNowMs,
    int? epoch,
  }) {
    if (receivedMs < sentMs) return;
    if (epoch != null && epoch != _epoch) return;
    final middle = sentMs + (receivedMs - sentMs) ~/ 2;
    _samples.add((
      roundTripMs: receivedMs - sentMs,
      offsetMs: serverNowMs - middle,
    ));
    if (_samples.length > maxSamples) _samples.removeAt(0);
  }

  /// La app volvió al frente: las muestras anteriores ya no sirven.
  void discardSamples() {
    _samples.clear();
    _epoch++;
  }

  int? get _offsetMs {
    if (_samples.isEmpty) return null;
    var best = _samples.first;
    for (final sample in _samples) {
      if (sample.roundTripMs < best.roundTripMs) best = sample;
    }
    return best.offsetMs;
  }

  /// Hora del servidor en ms desde 1970; `null` si aún no hay muestras.
  int? nowMs() {
    final offset = _offsetMs;
    return offset == null ? null : _monotonic() + offset;
  }

  /// Valor de [monotonicMs] que corresponde a la hora del servidor [serverMs].
  int? monotonicAt(int serverMs) {
    final offset = _offsetMs;
    return offset == null ? null : serverMs - offset;
  }
}
