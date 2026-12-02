// Cuentas del inicio sincronizado de una sesión de «Meditar juntos».
//
// Todas son puras y usan milisegundos. El ancla es la hora del servidor en la
// que debe sonar la campana de inicio; quien llega tarde entra con el audio
// ya avanzado para terminar junto con las demás personas.

/// Preparación fija de una sesión sincronizada.
const kTimerSyncPrepMs = 30000;

/// Una sesión con menos tiempo que esto por delante ya no se empieza.
const kTimerSyncMinPlannedMs = 60000;

/// Margen mínimo entre armar la sesión y su ancla.
const kTimerSyncLeadMs = 5000;

/// Las correcciones solo se permiten antes de `prepMs − 1500`.
const kTimerSyncDriftWindowMs = 1500;

/// Desfase que amerita corregir.
const kTimerSyncDriftToleranceMs = 250;

/// Tope de correcciones por sesión.
const kTimerSyncMaxCorrections = 3;

/// Saltos como máximo para acomodar el arranque si el salto tarda.
const kTimerSyncMaxStartSeeks = 3;

/// Ancla y duración de una sesión sincronizada.
typedef TimerSyncPlan = ({int anchorMs, int plannedMs});

/// Ancla = `max(startMs, nowMs + 5 s)` redondeada hacia arriba para que el
/// tiempo hasta [endMs] sea un número entero de segundos. Devuelve `null`
/// cuando quedan menos de 60 s («La sesión está por terminar.»).
TimerSyncPlan? timerSyncPlan({
  required int startMs,
  required int endMs,
  required int nowMs,
}) {
  final earliest = nowMs + kTimerSyncLeadMs;
  var anchor = startMs;
  if (earliest > startMs) {
    final remaining = endMs - earliest;
    if (remaining < kTimerSyncMinPlannedMs) return null;
    anchor = endMs - (remaining ~/ 1000) * 1000;
  }
  final planned = endMs - anchor;
  if (planned < kTimerSyncMinPlannedMs) return null;
  return (anchorMs: anchor, plannedMs: planned);
}

/// Posición del audio que corresponde a faltar [leadMs] para el ancla
/// (negativo si el ancla ya pasó).
int timerSyncPosition({required int prepMs, required int leadMs}) {
  final position = prepMs - leadMs;
  return position < 0 ? 0 : position;
}

/// La sesión ya no alcanza: quedan menos de 60 s de práctica.
bool timerSyncExpired({
  required int positionMs,
  required int prepMs,
  required int plannedMs,
}) => positionMs > prepMs + plannedMs - kTimerSyncMinPlannedMs;

/// Posición a la que hay que saltar para corregir un desfase, o `null` si no
/// toca corregir: solo durante la preparación (antes de `prepMs − 1500`), con
/// más de 250 ms de error y hasta 3 veces.
int? timerSyncCorrection({
  required int positionMs,
  required int targetMs,
  required int prepMs,
  required int corrections,
}) {
  if (corrections >= kTimerSyncMaxCorrections) return null;
  final limit = prepMs - kTimerSyncDriftWindowMs;
  if (positionMs >= limit || targetMs >= limit) return null;
  if ((positionMs - targetMs).abs() <= kTimerSyncDriftToleranceMs) return null;
  return targetMs;
}
