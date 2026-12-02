import 'dart:async';

import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';

/// Inicio de la sesión de prueba, en hora del servidor.
final kSessionStart = DateTime.utc(2026, 12, 9, 1);

/// Servidor de sesiones de mentira. Su hora es `serverStartMs` más lo que
/// haya avanzado [monotonic]; cada respuesta alimenta el [ServerClock] como
/// lo hace el repositorio real.
class FakeSocialSessionsRepository implements SocialSessionsRepository {
  FakeSocialSessionsRepository({
    required this.clock,
    required this.serverStartMs,
    SocialSession? session,
  }) : session =
           session ??
           SocialSession(
             id: 's1',
             title: 'Sesión de la tarde',
             startsAt: kSessionStart,
             endsAt: kSessionStart.add(const Duration(minutes: 20)),
             phase: SocialSessionPhase.upcoming,
           ),
       _monotonicStart = clock.monotonicMs();

  final ServerClock clock;
  final int serverStartMs;
  final int _monotonicStart;

  SocialSession session;
  bool cancelled = false;
  int count = 3;
  int? participantsCount;

  /// Peticiones en orden: `GET list`, `GET`, `POST foreground open handoff`,
  /// `POST sitting`, `DELETE <entryId>`.
  final calls = <String>[];
  final heartbeats =
      <({String entryId, bool sitting, bool open, bool handoff})>[];
  final leaves = <String>[];

  /// Entradas que el servidor ya cerró: su latido contesta 409 `closed`.
  final closedEntries = <String>{};

  /// Errores que lanzan las siguientes peticiones, en orden.
  final failures = <Object>[];

  /// Si no es null, cada latido espera a que se complete.
  Completer<void>? gate;

  int get serverNowMs => serverStartMs + clock.monotonicMs() - _monotonicStart;

  SocialSessionPhase get _phase => session.phaseAt(serverNowMs);

  void _sample() {
    final now = clock.monotonicMs();
    clock.addSample(sentMs: now, receivedMs: now, serverNowMs: serverNowMs);
  }

  void _maybeFail() {
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }

  SocialSession get _current => session.copyWith(
    cancelled: cancelled,
    phase: _phase,
    count: count,
    participantsCount: _phase == SocialSessionPhase.ended
        ? participantsCount
        : null,
  );

  @override
  Future<List<SocialSession>> fetchSessions() async {
    calls.add('GET list');
    _maybeFail();
    _sample();
    return [_current];
  }

  @override
  Future<SocialSession> fetchSession(String id) async {
    calls.add('GET');
    _maybeFail();
    _sample();
    return _current;
  }

  @override
  Future<SocialPresence> heartbeat(
    String id, {
    required String entryId,
    bool sitting = false,
    bool open = false,
    bool handoff = false,
  }) async {
    calls.add(
      'POST ${sitting ? 'sitting' : 'foreground'}'
      '${open ? ' open' : ''}${handoff ? ' handoff' : ''}',
    );
    heartbeats.add((
      entryId: entryId,
      sitting: sitting,
      open: open,
      handoff: handoff,
    ));
    await gate?.future;
    _maybeFail();
    final phase = _phase;
    if (closedEntries.contains(entryId) ||
        (!cancelled &&
            phase != SocialSessionPhase.lobby &&
            phase != SocialSessionPhase.live)) {
      throw const ApiRejectedError(statusCode: 409, code: 'closed');
    }
    _sample();
    return SocialPresence(
      startsAt: session.startsAt,
      endsAt: session.endsAt,
      cancelled: cancelled,
      phase: phase,
      count: count,
    );
  }

  @override
  Future<void> leave(String id, {required String entryId}) async {
    calls.add('DELETE $entryId');
    leaves.add(entryId);
    closedEntries.add(entryId);
    _maybeFail();
  }
}
