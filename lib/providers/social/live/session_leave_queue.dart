import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';

import '../../../exceptions/app_error.dart';
import '../../../models/social/live/server_clock.dart';
import '../../../models/social/social_error_code.dart';
import '../../../repositories/social/live/social_sessions_repository.dart';
import '../social_generation_provider.dart';
import 'server_clock_provider.dart';

/// Esperas entre intentos de soltar un lugar.
const kSessionLeaveBackoff = [
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 20),
  Duration(seconds: 30),
];

/// Sin hora del final, cuántas veces se intenta antes de dejarlo.
const kSessionLeaveMaxBlindAttempts = 20;

int _lastEntryMs = 0;

/// Identificador de una entrada a la sala: UUIDv7 con la hora del servidor,
/// no la del teléfono, y siempre mayor que el anterior. El servidor ordena
/// las entradas por esa hora (CM-2C-07).
/// Sin muestra del servidor no hay entrada (CM-2C-21): la sala pide una
/// antes.
String newSessionEntryId(ServerClock clock) {
  final now = clock.nowMs();
  if (now == null) {
    throw StateError('Sin hora del servidor para fechar la entrada');
  }
  final ms = math.max(now, _lastEntryMs + 1);
  _lastEntryMs = ms;
  return const Uuid().v7(config: V7Options(ms, null));
}

/// Lugares por soltar (`DELETE presence`) que aún no confirma el servidor.
///
/// Vive más que la sala: si alguien sale sin red, se sigue intentando con
/// esperas crecientes hasta que el servidor conteste, la sesión termine o
/// cambie la cuenta (CM-2C-06). Un latido que sí llega avisa que volvió la
/// red y reintenta enseguida.
class SessionLeaveQueue {
  SessionLeaveQueue({
    required SocialSessionsRepository repository,
    required ServerClock clock,
    required int Function() account,
  }) : _repository = repository,
       _clock = clock,
       _account = account;

  final SocialSessionsRepository _repository;
  final ServerClock _clock;
  final int Function() _account;

  final _pending =
      <({String sessionId, String entryId, int? endMs, int account})>[];
  int _failures = 0;
  Timer? _timer;
  bool _sending = false;
  bool _disposed = false;

  /// Entradas que esperan confirmación, en orden.
  List<String> get pendingEntries => [for (final p in _pending) p.entryId];

  /// Suelta el lugar de [entryId]; [endMs] es el final de la sesión en hora
  /// del servidor, después del cual el lugar vence solo.
  /// [account] es la generación de la cuenta con la que se abrió la sala:
  /// si ya cambió, la salida se descarta (CM-2C-20).
  void add(
    String sessionId,
    String entryId, {
    required int account,
    int? endMs,
  }) {
    if (_disposed) return;
    _pending.add((
      sessionId: sessionId,
      entryId: entryId,
      endMs: endMs,
      account: account,
    ));
    _failures = 0;
    _timer?.cancel();
    _timer = null;
    unawaited(_flush());
  }

  /// Volvió la red: lo pendiente se intenta ya.
  void retryNow() {
    if (_pending.isEmpty || _sending || _disposed) return;
    _timer?.cancel();
    _timer = null;
    unawaited(_flush());
  }

  bool _expired(
    ({String sessionId, String entryId, int? endMs, int account}) item,
  ) {
    if (item.account != _account()) return true;
    final endMs = item.endMs;
    final now = _clock.nowMs();
    if (endMs != null && now != null) return now >= endMs;
    return endMs == null && _failures >= kSessionLeaveMaxBlindAttempts;
  }

  Future<void> _flush() async {
    if (_sending || _disposed) return;
    _sending = true;
    try {
      while (_pending.isNotEmpty && !_disposed) {
        final item = _pending.first;
        if (_expired(item)) {
          _pending.removeAt(0);
          continue;
        }
        try {
          await _repository.leave(item.sessionId, entryId: item.entryId);
          _pending.remove(item);
          _failures = 0;
        } on ApiRejectedError catch (error) {
          // El servidor contestó: ese lugar ya no existe o no se puede
          // soltar; no tiene caso insistir.
          _pending.remove(item);
          if (error.code == SocialErrorCode.rateLimited) {
            _pending.insert(0, item);
            _scheduleRetry();
            return;
          }
        } catch (_) {
          _scheduleRetry();
          return;
        }
      }
    } finally {
      _sending = false;
    }
  }

  void _scheduleRetry() {
    if (_disposed) return;
    _failures++;
    final wait =
        kSessionLeaveBackoff[math.min(_failures, kSessionLeaveBackoff.length) -
            1];
    _timer?.cancel();
    _timer = Timer(wait, () {
      _timer = null;
      unawaited(_flush());
    });
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

/// Una sola cola para toda la app: sobrevive a la pantalla de la sala.
final sessionLeaveQueueProvider = Provider<SessionLeaveQueue>((ref) {
  final queue = SessionLeaveQueue(
    repository: ref.read(socialSessionsRepositoryProvider),
    clock: ref.read(serverClockProvider),
    account: () => ref.read(socialGenerationProvider),
  );
  ref.onDispose(queue.dispose);
  return queue;
});
