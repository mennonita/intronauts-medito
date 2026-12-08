import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Duración exacta de la ventana inmediata tras el fallecimiento (45 minutos).
const int bardoImmediateWindowMs = 45 * 60 * 1000;

/// Duración total del recorrido del Bardo en días calendario locales (3 + 49).
const int bardoTotalDays = 52;

/// Días de transición al cierre de cada uno de los 7 ciclos de 7 días.
const List<int> bardoTransitionDays = <int>[10, 17, 24, 31, 38, 45, 52];

const String nonexistentLocalTimeMessage =
    'Esa hora no existe en esa zona horaria (cambio de horario). Elige otra.';
const String invalidTimeZoneMessage = 'Zona horaria inválida.';
const String invalidLocalTimeMessage = 'Fecha u hora inválida.';
const String futureDeathTimeMessage =
    'La fecha y hora de fallecimiento no puede estar en el futuro.';

const int _dayMs = 86400000;
const int _minuteMs = 60000;

final RegExp _zonePattern = RegExp(
  r'^[A-Za-z][A-Za-z0-9_+-]*(\/[A-Za-z0-9_+-]+){0,2}$',
);
final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final RegExp _timePattern = RegExp(r'^(\d{2}):(\d{2})(?::(\d{2}))?$');
final RegExp _localPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2}))?$',
);

/// Etapa del Bardo con paridad exacta con `packages/contracts/src/bardo.ts`.
enum BardoStageKind {
  immediate('immediate'),
  unconscious('unconscious'),
  bardoCycle('bardo_cycle'),
  archived('archived');

  const BardoStageKind(this.wire);

  final String wire;

  static BardoStageKind? tryParse(String? raw) {
    switch (raw) {
      case 'immediate':
        return BardoStageKind.immediate;
      case 'unconscious':
        return BardoStageKind.unconscious;
      case 'bardo_cycle':
      case 'cycle':
        return BardoStageKind.bardoCycle;
      case 'archived':
        return BardoStageKind.archived;
      default:
        return null;
    }
  }
}

/// Motivos de rechazo deterministas al calcular la etapa del Bardo.
enum BardoStageErrorReason {
  invalidTimeZone('invalid-time-zone'),
  invalidLocalTime('invalid-local-time'),
  nonexistentLocalTime('nonexistent-local-time'),
  futureDeathTime('future-death-time');

  const BardoStageErrorReason(this.wire);

  final String wire;
}

/// Resultado de `computeBardoStage`: etapa válida o error estructurado.
sealed class BardoStageResult {
  const BardoStageResult();

  bool get ok;
}

/// Etapa calculada del Bardo en una fecha/hora y zona horaria IANA válidas.
class BardoStageComputed extends BardoStageResult {
  const BardoStageComputed({
    required this.stage,
    required this.dayNumber,
    required this.cycleNumber,
    required this.dayInCycle,
    required this.isTransitionDay,
    required this.nextTransitionDay,
    required this.daysRemainingInBardo,
    required this.elapsedMinutes,
    required this.deathInstantIso,
    required this.ambiguousDeathTime,
    required this.stageLabel,
  });

  @override
  bool get ok => true;

  final BardoStageKind stage;
  final int dayNumber;
  final int? cycleNumber;
  final int? dayInCycle;
  final bool isTransitionDay;
  final int? nextTransitionDay;
  final int daysRemainingInBardo;
  final int elapsedMinutes;
  final String deathInstantIso;
  final bool ambiguousDeathTime;
  final String stageLabel;

  @override
  bool operator ==(Object other) =>
      other is BardoStageComputed &&
      other.stage == stage &&
      other.dayNumber == dayNumber &&
      other.cycleNumber == cycleNumber &&
      other.dayInCycle == dayInCycle &&
      other.isTransitionDay == isTransitionDay &&
      other.nextTransitionDay == nextTransitionDay &&
      other.daysRemainingInBardo == daysRemainingInBardo &&
      other.elapsedMinutes == elapsedMinutes &&
      other.deathInstantIso == deathInstantIso &&
      other.ambiguousDeathTime == ambiguousDeathTime &&
      other.stageLabel == stageLabel;

  @override
  int get hashCode => Object.hash(
    stage,
    dayNumber,
    cycleNumber,
    dayInCycle,
    isTransitionDay,
    nextTransitionDay,
    daysRemainingInBardo,
    elapsedMinutes,
    deathInstantIso,
    ambiguousDeathTime,
    stageLabel,
  );
}

/// Error determinista cuando la fecha, hora o zona horaria no son válidas.
class BardoStageError extends BardoStageResult {
  const BardoStageError({required this.reason, required this.message});

  @override
  bool get ok => false;

  final BardoStageErrorReason reason;
  final String message;

  @override
  bool operator ==(Object other) =>
      other is BardoStageError &&
      other.reason == reason &&
      other.message == message;

  @override
  int get hashCode => Object.hash(reason, message);
}

/// Inicializa la base de datos IANA de `package:timezone` si aún no está lista.
void ensureBardoTimeZonesInitialized() {
  if (!tz.timeZoneDatabase.isInitialized) {
    tzdata.initializeTimeZones();
  }
}

/// Resuelve un identificador IANA sin distinguir mayúsculas/minúsculas,
/// igualando el comportamiento de `Intl.DateTimeFormat` en TypeScript.
tz.Location? _resolveBardoLocation(String timeZone) {
  ensureBardoTimeZonesInitialized();
  try {
    return tz.getLocation(timeZone);
  } on tz.LocationNotFoundException {
    final lower = timeZone.toLowerCase();
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }
}

/// `true` si [timeZone] es un identificador IANA reconocido (o `UTC`).
/// Rechaza desfases fijos como `"+06:00"`.
bool isValidBardoTimeZone(String timeZone) {
  if (timeZone.isEmpty ||
      timeZone.length > 64 ||
      !_zonePattern.hasMatch(timeZone)) {
    return false;
  }
  return _resolveBardoLocation(timeZone) != null;
}

/// Resultado interno de la conversión de hora local en zona IANA a instante UTC.
typedef _ZonedLocalResolution = ({
  bool ok,
  DateTime? instantUtc,
  bool ambiguous,
  BardoStageErrorReason? reason,
  String? message,
});

int? _utcDayIndex(String isoDate) {
  final match = _datePattern.firstMatch(isoDate);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final utc = DateTime.utc(year, month, day);
  if (utc.year != year || utc.month != month || utc.day != day) {
    return null;
  }
  return (utc.millisecondsSinceEpoch / _dayMs).floor();
}

int? _parseLocalWallMs(String local) {
  final match = _localPattern.firstMatch(local);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = match.group(6) != null ? int.parse(match.group(6)!) : 0;
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour > 23 ||
      minute > 59 ||
      second > 59) {
    return null;
  }
  final wall = DateTime.utc(year, month, day, hour, minute, second);
  if (wall.year != year || wall.month != month || wall.day != day) {
    return null;
  }
  return wall.millisecondsSinceEpoch;
}

_ZonedLocalResolution _zonedLocalToInstant(String local, String timeZone) {
  if (!isValidBardoTimeZone(timeZone)) {
    return (
      ok: false,
      instantUtc: null,
      ambiguous: false,
      reason: BardoStageErrorReason.invalidTimeZone,
      message: invalidTimeZoneMessage,
    );
  }
  final wallMs = _parseLocalWallMs(local);
  if (wallMs == null) {
    return (
      ok: false,
      instantUtc: null,
      ambiguous: false,
      reason: BardoStageErrorReason.invalidLocalTime,
      message: invalidLocalTimeMessage,
    );
  }

  final location = _resolveBardoLocation(timeZone)!;
  final offsets = <int>{
    location.timeZone(wallMs - _dayMs).offset.inMilliseconds,
    location.timeZone(wallMs + _dayMs).offset.inMilliseconds,
  };

  final matches = <int>[];
  for (final offset in offsets) {
    final candidate = wallMs - offset;
    if (location.timeZone(candidate).offset.inMilliseconds ==
        wallMs - candidate) {
      matches.add(candidate);
    }
  }
  matches.sort();

  if (matches.isEmpty) {
    return (
      ok: false,
      instantUtc: null,
      ambiguous: false,
      reason: BardoStageErrorReason.nonexistentLocalTime,
      message: nonexistentLocalTimeMessage,
    );
  }

  return (
    ok: true,
    instantUtc: DateTime.fromMillisecondsSinceEpoch(matches.first, isUtc: true),
    ambiguous: matches.length > 1,
    reason: null,
    message: null,
  );
}

String _formatUtcIsoMillis(DateTime instantUtc) {
  final utc = instantUtc.toUtc();
  final y = utc.year.toString().padLeft(4, '0');
  final m = utc.month.toString().padLeft(2, '0');
  final d = utc.day.toString().padLeft(2, '0');
  final hh = utc.hour.toString().padLeft(2, '0');
  final mm = utc.minute.toString().padLeft(2, '0');
  final ss = utc.second.toString().padLeft(2, '0');
  final ms = utc.millisecond.toString().padLeft(3, '0');
  return '$y-$m-${d}T$hh:$mm:$ss.${ms}Z';
}

/// Calcula la etapa actual del Bardo a partir de la fecha/hora local del
/// fallecimiento en la zona IANA indicada (PLAN §3.7 F13):
/// - Rechaza zonas horarias inválidas, horas inexistentes (salto de primavera
///   DST) y fechas/horas futuras.
/// - En horas ambiguas (regreso de otoño DST) elige deterministamente el
///   instante UTC más temprano.
/// - Durante los primeros 45 minutos exactos (`elapsedMs < 45 min`), permanece
///   en `immediate` con `dayNumber = 1` incluso si cruza la medianoche local.
/// - A partir de 45 minutos: días 1–3 = `unconscious`, días 4–52 = 7 ciclos de
///   7 días con días de transición en 10, 17, 24, 31, 38, 45 y 52, y > 52 =
///   `archived`.
BardoStageResult computeBardoStage({
  required String deathDate,
  String? deathTime,
  required String timezone,
  DateTime? now,
}) {
  if (!isValidBardoTimeZone(timezone)) {
    return const BardoStageError(
      reason: BardoStageErrorReason.invalidTimeZone,
      message: invalidTimeZoneMessage,
    );
  }

  final deathDayIdx = _utcDayIndex(deathDate);
  if (deathDayIdx == null) {
    return const BardoStageError(
      reason: BardoStageErrorReason.invalidLocalTime,
      message: invalidLocalTimeMessage,
    );
  }

  final rawTime = deathTime?.trim();
  final normalizedTime = (rawTime != null && rawTime.isNotEmpty)
      ? rawTime
      : '00:00';
  if (!_timePattern.hasMatch(normalizedTime)) {
    return const BardoStageError(
      reason: BardoStageErrorReason.invalidLocalTime,
      message: invalidLocalTimeMessage,
    );
  }

  final localDateTime = '${deathDate}T$normalizedTime';
  final zoned = _zonedLocalToInstant(localDateTime, timezone);
  if (!zoned.ok || zoned.instantUtc == null) {
    return BardoStageError(
      reason: zoned.reason ?? BardoStageErrorReason.invalidLocalTime,
      message: zoned.message ?? invalidLocalTimeMessage,
    );
  }

  final nowUtc = (now ?? DateTime.now()).toUtc();
  final elapsedMs =
      nowUtc.millisecondsSinceEpoch - zoned.instantUtc!.millisecondsSinceEpoch;
  if (elapsedMs < 0) {
    return const BardoStageError(
      reason: BardoStageErrorReason.futureDeathTime,
      message: futureDeathTimeMessage,
    );
  }

  final elapsedMinutes = elapsedMs ~/ _minuteMs;
  final deathInstantIso = _formatUtcIsoMillis(zoned.instantUtc!);

  if (elapsedMs < bardoImmediateWindowMs) {
    return BardoStageComputed(
      stage: BardoStageKind.immediate,
      dayNumber: 1,
      cycleNumber: null,
      dayInCycle: null,
      isTransitionDay: false,
      nextTransitionDay: 10,
      daysRemainingInBardo: bardoTotalDays - 1,
      elapsedMinutes: elapsedMinutes,
      deathInstantIso: deathInstantIso,
      ambiguousDeathTime: zoned.ambiguous,
      stageLabel: 'Disolución inmediata (primeros 45 minutos)',
    );
  }

  final location = _resolveBardoLocation(timezone)!;
  final nowLocal = tz.TZDateTime.fromMillisecondsSinceEpoch(
    location,
    nowUtc.millisecondsSinceEpoch,
  );
  final nowLocalDate =
      '${nowLocal.year.toString().padLeft(4, '0')}-'
      '${nowLocal.month.toString().padLeft(2, '0')}-'
      '${nowLocal.day.toString().padLeft(2, '0')}';
  final nowDayIdx = _utcDayIndex(nowLocalDate);
  if (nowDayIdx == null) {
    return const BardoStageError(
      reason: BardoStageErrorReason.invalidLocalTime,
      message: invalidLocalTimeMessage,
    );
  }

  final rawDayNumber = nowDayIdx - deathDayIdx + 1;
  final dayNumber = rawDayNumber < 1 ? 1 : rawDayNumber;

  if (dayNumber <= 3) {
    return BardoStageComputed(
      stage: BardoStageKind.unconscious,
      dayNumber: dayNumber,
      cycleNumber: null,
      dayInCycle: null,
      isTransitionDay: false,
      nextTransitionDay: 10,
      daysRemainingInBardo: bardoTotalDays - dayNumber,
      elapsedMinutes: elapsedMinutes,
      deathInstantIso: deathInstantIso,
      ambiguousDeathTime: zoned.ambiguous,
      stageLabel: 'Estado de absorción (día $dayNumber de 3)',
    );
  }

  if (dayNumber <= bardoTotalDays) {
    final offset = dayNumber - 4;
    final cycleNumber = (offset ~/ 7) + 1;
    final dayInCycle = (offset % 7) + 1;
    final isTransitionDay = dayInCycle == 7;
    int? nextTransitionDay;
    for (final day in bardoTransitionDays) {
      if (day >= dayNumber) {
        nextTransitionDay = day;
        break;
      }
    }

    return BardoStageComputed(
      stage: BardoStageKind.bardoCycle,
      dayNumber: dayNumber,
      cycleNumber: cycleNumber,
      dayInCycle: dayInCycle,
      isTransitionDay: isTransitionDay,
      nextTransitionDay: nextTransitionDay,
      daysRemainingInBardo: bardoTotalDays - dayNumber,
      elapsedMinutes: elapsedMinutes,
      deathInstantIso: deathInstantIso,
      ambiguousDeathTime: zoned.ambiguous,
      stageLabel: isTransitionDay
          ? 'Ciclo $cycleNumber del Bardo — día de transición (día $dayNumber)'
          : 'Ciclo $cycleNumber del Bardo (día $dayInCycle de 7)',
    );
  }

  return BardoStageComputed(
    stage: BardoStageKind.archived,
    dayNumber: dayNumber,
    cycleNumber: null,
    dayInCycle: null,
    isTransitionDay: false,
    nextTransitionDay: null,
    daysRemainingInBardo: 0,
    elapsedMinutes: elapsedMinutes,
    deathInstantIso: deathInstantIso,
    ambiguousDeathTime: zoned.ambiguous,
    stageLabel: 'Ciclo de 49 días concluido',
  );
}

/// Valida y calcula la etapa lanzando [ArgumentError] si la fecha, hora o zona
/// no son válidas. Útil para flujos que prefieren excepciones explícitas.
BardoStageComputed computeBardoStageOrThrow({
  required String deathDate,
  String? deathTime,
  required String timezone,
  DateTime? now,
}) {
  final result = computeBardoStage(
    deathDate: deathDate,
    deathTime: deathTime,
    timezone: timezone,
    now: now,
  );
  return switch (result) {
    BardoStageComputed() => result,
    BardoStageError(:final reason, :final message) => throw ArgumentError(
      '${reason.wire}: $message',
    ),
  };
}
