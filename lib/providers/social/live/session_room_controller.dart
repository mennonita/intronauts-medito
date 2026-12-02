import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../exceptions/app_error.dart';
import '../../../models/social/live/server_clock.dart';
import '../../../models/social/live/social_group_models.dart';
import '../../../models/social/live/social_session_models.dart';
import '../../../models/social/live/timer_sync.dart';
import '../../../models/social/social_error_code.dart';
import '../../../repositories/social/live/social_sessions_repository.dart';
import 'session_leave_queue.dart';

/// Confirma que el audio de una corrida de verdad avanza: al menos 1 s de
/// avance en pasos pequeños mientras suena. Un salto (el de inicio o una
/// corrección) o un `playing` sin avance no cuentan (CM-2C-04).
class PlaybackProgressProbe {
  static const neededMs = 1000;
  static const maxStepMs = 3000;

  String? _runId;
  int? _last;
  int _advanced = 0;

  bool observe({
    required String runId,
    required bool playing,
    required int positionMs,
  }) {
    if (runId != _runId) {
      _runId = runId;
      _last = null;
      _advanced = 0;
    }
    if (!playing) {
      _last = null;
      return false;
    }
    final last = _last;
    _last = positionMs;
    if (last == null) return false;
    final step = positionMs - last;
    // Hacia atrás o de golpe: fue un salto, no avance.
    if (step <= 0 || step > maxStepMs) return false;
    _advanced += step;
    return _advanced >= neededMs;
  }
}

/// Lo que la sala muestra en cada momento.
enum SessionRoomStage {
  loading,

  /// Falta más de 15 minutos: la sala aún no abre.
  upcoming,

  /// Sala de espera con cuenta regresiva y personas esperando.
  lobby,

  /// El latido de relevo va en camino; enseguida se abre el temporizador.
  starting,

  /// El temporizador de la sesión está abierto encima de la sala.
  sitting,

  /// La sesión ya empezó y la persona no está meditando: «Unirme ahora».
  live,
  ended,
  cancelled,
  banned,
  unavailable,
}

/// Aviso corto que la sala muestra una vez.
enum SessionRoomNotice {
  /// «La sesión está por terminar.»: ya no alcanza a empezar.
  ending,

  /// «La sesión ya terminó.»: venció justo al arrancar.
  alreadyEnded,
}

/// Por qué se cerró el temporizador sin haber sonado.
enum SessionTimerOutcome { tooLate, failed }

/// Ventana de la sesión que recibe el temporizador (hora del servidor, ms).
typedef SessionSyncWindow = ({int startMs, int endMs});

/// Sala de una sesión de «Meditar juntos» (K5, CM-18/19/27/56/58).
///
/// - En la sala de espera manda latidos `foreground` cada 15 s (cada 5 s en
///   los últimos 30 s). Sin latidos con la app en segundo plano; uno inmediato
///   al volver.
/// - A 10 s del inicio manda el latido de relevo y abre el temporizador con
///   la ventana que contestó el servidor.
/// - `sitting` se manda solo cuando el reproductor confirma que el audio
///   avanzó (hasta 3 intentos en 20 s). Ese lugar dura hasta el final.
/// - Con la sesión en curso y sin meditar no guarda lugar: solo consulta.
/// - Cada entrada a la sala lleva su `entryId`; al soltar el lugar se estrena
///   otro, así un latido viejo que llega tarde nunca revive el lugar.
///
/// La hora siempre sale de [ServerClock]; la del teléfono no se usa.
class SessionRoomController extends ChangeNotifier {
  SessionRoomController({
    required this.sessionId,
    required SocialSessionsRepository repository,
    required ServerClock clock,
    required String Function() newEntryId,
    required bool Function() isCurrent,
    SocialSession? initial,
    SessionLeaveQueue? leaveQueue,
    int account = 0,
  }) : _account = account,
       _repository = repository,
       _clock = clock,
       _newEntryId = newEntryId,
       _isCurrent = isCurrent,
       _session = initial,
       _leaves =
           leaveQueue ??
           SessionLeaveQueue(
             repository: repository,
             clock: clock,
             account: () => account,
           );

  static const tick = Duration(seconds: 1);
  static const heartbeatInterval = Duration(seconds: 15);
  static const finalHeartbeatInterval = Duration(seconds: 5);
  static const finalStretch = Duration(seconds: 30);
  static const handoffLead = Duration(seconds: 10);
  static const upcomingPoll = Duration(seconds: 30);
  static const retryDelay = Duration(seconds: 5);
  static const sittingAttempts = 3;

  /// Margen para dar por terminada la sesión al cerrar el temporizador.
  static const endGrace = Duration(seconds: 5);

  final String sessionId;

  /// Generación de la cuenta al abrir la sala: los lugares por soltar se
  /// mandan solo con esa cuenta (CM-2C-20).
  final int _account;
  final SocialSessionsRepository _repository;
  final ServerClock _clock;
  final String Function() _newEntryId;

  /// Los lugares por soltar se confirman aquí, aun después de cerrar la
  /// sala (CM-2C-06).
  final SessionLeaveQueue _leaves;

  /// Falso cuando cambió la cuenta: toda respuesta en vuelo se descarta.
  final bool Function() _isCurrent;

  /// La vista abre el temporizador con esta ventana y, cuando su pantalla
  /// se cierra, llama a [onTimerClosed].
  void Function(SessionSyncWindow window)? onStartTimer;

  SocialSession? _session;
  SessionRoomStage _stage = SessionRoomStage.loading;
  SessionRoomNotice? _notice;
  bool _connectionLost = false;

  // La entrada se crea al usarse por primera vez: para entonces ya hay
  // hora del servidor con la que fecharla (CM-2C-07).
  String? _entry;
  String get _entryId => _entry ??= _newEntryId();
  // El servidor ya contestó el primer latido de esta entrada.
  bool _opened = false;
  // Esta entrada tiene (o puede tener) un lugar guardado en el servidor.
  bool _holding = false;
  bool _closedRetried = false;

  Timer? _ticker;
  bool _appActive = true;
  bool _busy = false;

  /// Sube con cada petición de la sala; la respuesta de una anterior se
  /// ignora. Así el relevo no espera a un latido normal (CM-2C-18).
  int _request = 0;
  bool _handingOff = false;
  bool _disposed = false;
  int _nextBeatAt = 0;

  bool _autoHandoffDone = false;
  int _handoffFailures = 0;
  bool _timerOpen = false;
  String? _runId;
  bool _sittingStarted = false;
  int _endedFetches = 0;
  // Ya no alcanza a empezar (quedan menos de 60 s): no se ofrece entrar.
  bool _joinClosed = false;

  SessionRoomStage get stage => _stage;
  SocialSession? get session => _session;
  SessionRoomNotice? get notice => _notice;
  bool get connectionLost => _connectionLost;
  int? get count => _session?.count;
  int? get participantsCount => _session?.participantsCount;

  /// Se puede ofrecer «Unirme ahora».
  bool get canJoin => _stage == SessionRoomStage.live && !_joinClosed;

  /// Segundos que faltan para el inicio; `null` sin hora del servidor.
  int? get secondsToStart {
    final now = _clock.nowMs();
    final session = _session;
    if (now == null || session == null) return null;
    final left = session.startMs - now;
    return left <= 0 ? 0 : (left + 999) ~/ 1000;
  }

  /// Minutos desde que empezó; `null` sin hora del servidor.
  int? get minutesSinceStart {
    final now = _clock.nowMs();
    final session = _session;
    if (now == null || session == null || now < session.startMs) return null;
    return (now - session.startMs) ~/ 60000;
  }

  bool get _terminal => switch (_stage) {
    SessionRoomStage.cancelled ||
    SessionRoomStage.banned ||
    SessionRoomStage.unavailable => true,
    _ => false,
  };

  bool get _alive => !_disposed && _isCurrent();

  /// Empieza a seguir la sesión.
  void open() {
    if (_ticker != null || _disposed) return;
    _ticker = Timer.periodic(tick, (_) => _tick());
    _tick();
  }

  void onAppPaused() => _appActive = false;

  /// Al volver, un latido o consulta inmediata (que además vuelve a dar la
  /// hora del servidor, porque las muestras viejas se descartan).
  void onAppResumed() {
    if (_disposed) return;
    _appActive = true;
    _nextBeatAt = 0;
    _tick();
  }

  void clearNotice() {
    if (_notice == null) return;
    _notice = null;
    notifyListeners();
  }

  void _set(SessionRoomStage stage) {
    if (_stage == stage) return;
    _stage = stage;
  }

  void _after(Duration delay) =>
      _nextBeatAt = _clock.monotonicMs() + delay.inMilliseconds;

  void _tick() {
    if (!_alive) return;
    _step();
    notifyListeners();
  }

  void _step() {
    if (!_appActive || _timerOpen || _terminal || _handingOff) return;
    final session = _session;
    final now = _clock.nowMs();
    // El relevo tiene prioridad: no espera a un latido o consulta en camino.
    if (session != null &&
        now != null &&
        !session.cancelled &&
        !_autoHandoffDone &&
        session.phaseAt(now) == SocialSessionPhase.lobby &&
        now >= session.startMs - handoffLead.inMilliseconds) {
      _set(SessionRoomStage.lobby);
      _autoHandoffDone = true;
      unawaited(_handoff());
      return;
    }
    if (_busy) return;
    final due = _clock.monotonicMs() >= _nextBeatAt;
    if (session == null || now == null) {
      // Sin sesión o sin hora del servidor: una consulta da las dos, y
      // enseguida toca el primer latido. Si falla, se reintenta en 5 s.
      if (due) unawaited(_refresh(null));
      return;
    }
    if (session.cancelled) {
      _set(SessionRoomStage.cancelled);
      return;
    }
    switch (session.phaseAt(now)) {
      case SocialSessionPhase.upcoming:
        _set(SessionRoomStage.upcoming);
        if (due) unawaited(_refresh(upcomingPoll));
      case SocialSessionPhase.lobby:
        _set(SessionRoomStage.lobby);
        if (due) unawaited(_heartbeat());
      case SocialSessionPhase.live:
        // Ya no hay relevo automático: entrar tarde es decisión de la persona.
        _autoHandoffDone = true;
        _set(SessionRoomStage.live);
        if (due) unawaited(_refresh(heartbeatInterval));
      case SocialSessionPhase.ended:
        _set(SessionRoomStage.ended);
        if (due &&
            session.participantsCount == null &&
            _endedFetches < sittingAttempts) {
          _endedFetches++;
          unawaited(_refresh(retryDelay));
        }
    }
  }

  Duration _heartbeatGap(SocialSession session) {
    final now = _clock.nowMs();
    return now != null && session.startMs - now <= finalStretch.inMilliseconds
        ? finalHeartbeatInterval
        : heartbeatInterval;
  }

  void _apply(SocialPresence presence) {
    final session = _session;
    if (session == null) return;
    _session = session.copyWith(
      startsAt: presence.startsAt,
      endsAt: presence.endsAt,
      cancelled: presence.cancelled,
      phase: presence.phase,
      count: presence.count,
    );
    if (presence.cancelled) _set(SessionRoomStage.cancelled);
  }

  /// Latido `foreground` de la sala de espera.
  Future<void> _heartbeat() async {
    _busy = true;
    final token = ++_request;
    final entry = _entryId;
    _holding = true;
    try {
      final presence = await _repository.heartbeat(
        sessionId,
        entryId: entry,
        open: !_opened,
      );
      if (!_alive || token != _request) return;
      if (entry == _entryId) _opened = true;
      _closedRetried = false;
      _connectionLost = false;
      // Hay red: lo que faltaba soltar sale ya.
      _leaves.retryNow();
      _apply(presence);
      final session = _session;
      _after(session == null ? heartbeatInterval : _heartbeatGap(session));
    } catch (error) {
      if (!_alive || token != _request) return;
      _onError(error);
    } finally {
      if (token == _request) _busy = false;
      if (_alive) notifyListeners();
    }
  }

  /// Consulta la sesión sin guardar lugar. Sin [next], la siguiente vuelta
  /// depende de lo que resulte: en la sala de espera toca latido enseguida.
  Future<void> _refresh(Duration? next) async {
    _busy = true;
    final token = ++_request;
    try {
      final fetched = await _repository.fetchSession(sessionId);
      if (!_alive || token != _request) return;
      _connectionLost = false;
      final previous = _session;
      _session = fetched.copyWith(
        count: fetched.count ?? previous?.count,
        participantsCount:
            fetched.participantsCount ?? previous?.participantsCount,
      );
      _after(
        next ??
            switch (fetched.phaseAt(_clock.nowMs())) {
              SocialSessionPhase.lobby => Duration.zero,
              SocialSessionPhase.live => heartbeatInterval,
              SocialSessionPhase.upcoming => upcomingPoll,
              SocialSessionPhase.ended => retryDelay,
            },
      );
    } catch (error) {
      if (!_alive || token != _request) return;
      _onError(error);
    } finally {
      if (token == _request) _busy = false;
      if (_alive) notifyListeners();
    }
  }

  /// Sin hora del servidor no se crea ninguna entrada ni se entra: primero
  /// una consulta que la traiga (CM-2C-21).
  Future<bool> _ensureClock() async {
    if (_clock.nowMs() != null) return true;
    try {
      final fetched = await _repository.fetchSession(sessionId);
      if (!_alive) return false;
      final previous = _session;
      _session = fetched.copyWith(
        count: fetched.count ?? previous?.count,
        participantsCount:
            fetched.participantsCount ?? previous?.participantsCount,
      );
    } catch (error) {
      if (!_alive) return false;
      _onError(error);
      return false;
    }
    return _clock.nowMs() != null;
  }

  void _onError(Object error) {
    if (error is ApiRejectedError) {
      switch (error.code) {
        case SocialErrorCode.banned:
          _set(SessionRoomStage.banned);
          return;
        case SocialErrorCode.notFound || kSocialUnauthorizedCode:
          _set(SessionRoomStage.unavailable);
          return;
        case SocialErrorCode.closed:
          // El lugar de esta entrada ya no existe. Con la sala aún abierta
          // se estrena UNA entrada nueva; si vuelve a pasar, la consulta
          // dice qué fue (terminó, se canceló o aún no abre).
          _rotateEntry();
          if (!_closedRetried) {
            _closedRetried = true;
            _nextBeatAt = 0;
          } else {
            _closedRetried = false;
            _after(Duration.zero);
            unawaited(_refreshAfterClosed());
          }
          return;
      }
    }
    _connectionLost = true;
    _after(retryDelay);
  }

  Future<void> _refreshAfterClosed() async {
    // Deja terminar la llamada que lo pidió antes de marcar otra en curso.
    await Future<void>.value();
    if (!_alive || _busy) return;
    await _refresh(retryDelay);
  }

  void _rotateEntry() {
    _entry = null;
    _opened = false;
    _holding = false;
  }

  /// Suelta el lugar de la entrada actual y estrena otra.
  Future<void> _leave() async {
    final entry = _entry;
    final held = _holding;
    _rotateEntry();
    if (!held || entry == null) return;
    // Se reintenta hasta que el servidor lo confirme o la sesión termine.
    _leaves.add(sessionId, entry, endMs: _session?.endMs, account: _account);
  }

  /// «Unirme ahora»: entrar a una sesión que ya empezó.
  Future<void> join() async {
    if (_handingOff || _timerOpen || _terminal || _disposed) return;
    await _handoff();
  }

  /// Latido de relevo y apertura del temporizador con la ventana que
  /// contestó el servidor.
  Future<void> _handoff() async {
    if (_handingOff) return;
    _handingOff = true;
    // Lo que esté en camino ya no cuenta: el relevo manda (CM-2C-18).
    final token = ++_request;
    _busy = true;
    try {
      await _handoffWith(token);
    } finally {
      _handingOff = false;
      if (token == _request) _busy = false;
      if (_alive) notifyListeners();
    }
  }

  Future<void> _handoffWith(int token) async {
    if (!await _ensureClock()) {
      if (_alive) {
        _recompute(_clock.nowMs());
        if (_stage == SessionRoomStage.lobby) _autoHandoffDone = false;
      }
      return;
    }
    if (!_alive || token != _request) return;
    final known = _session;
    if (known == null) return;
    final before = _clock.nowMs();
    if (before != null && _tooLate(known.endMs, before)) {
      // Sin latido: no queda ningún lugar guardado.
      _notice = SessionRoomNotice.ending;
      _joinClosed = true;
      notifyListeners();
      return;
    }
    _set(SessionRoomStage.starting);
    notifyListeners();
    final entry = _entryId;
    _holding = true;
    try {
      final presence = await _repository.heartbeat(
        sessionId,
        entryId: entry,
        open: !_opened,
        handoff: true,
      );
      if (!_alive || token != _request) return;
      if (entry == _entryId) _opened = true;
      _closedRetried = false;
      _connectionLost = false;
      _handoffFailures = 0;
      _apply(presence);
      if (presence.cancelled) return;
      final now = _clock.nowMs();
      if (now == null) throw StateError('Sin hora del servidor');
      if (_tooLate(presence.endMs, now)) {
        _notice = SessionRoomNotice.ending;
        _joinClosed = true;
        _recompute(now);
        await _leave();
        return;
      }
      if (presence.startMs - now >
          handoffLead.inMilliseconds + finalHeartbeatInterval.inMilliseconds) {
        // El inicio se movió: se vuelve a la sala de espera.
        _autoHandoffDone = false;
        _recompute(now);
        _after(_heartbeatGap(_session ?? known));
        return;
      }
      if (!_appActive) {
        // La app pasó a segundo plano: no se abre nada. Al volver se revisa
        // la ventana y, si aún toca, se repite el relevo (CM-2C-19).
        _autoHandoffDone = false;
        _recompute(now);
        _nextBeatAt = 0;
        return;
      }
      _timerOpen = true;
      _runId = null;
      _sittingStarted = false;
      _set(SessionRoomStage.sitting);
      final start = onStartTimer;
      if (start == null) {
        _timerOpen = false;
        return;
      }
      start((startMs: presence.startMs, endMs: presence.endMs));
    } catch (error) {
      if (!_alive || token != _request) return;
      _recompute(_clock.nowMs());
      if (error is ApiRejectedError) {
        _onError(error);
      } else {
        _connectionLost = true;
        _after(retryDelay);
      }
      // Un fallo de red antes del inicio se reintenta enseguida, pocas veces.
      if (_stage == SessionRoomStage.lobby &&
          ++_handoffFailures < sittingAttempts) {
        _autoHandoffDone = false;
      }
    }
  }

  bool _tooLate(int endMs, int nowMs) =>
      timerSyncPlan(startMs: nowMs, endMs: endMs, nowMs: nowMs) == null;

  /// Vuelve a calcular qué toca mostrar según la hora del servidor.
  void _recompute(int? now) {
    final session = _session;
    if (session == null || _terminal) return;
    if (session.cancelled) {
      _set(SessionRoomStage.cancelled);
      return;
    }
    _set(switch (session.phaseAt(now)) {
      SocialSessionPhase.upcoming => SessionRoomStage.upcoming,
      SocialSessionPhase.lobby => SessionRoomStage.lobby,
      SocialSessionPhase.live => SessionRoomStage.live,
      SocialSessionPhase.ended => SessionRoomStage.ended,
    });
  }

  /// El temporizador de esta sesión ya tiene `runId`.
  void onTimerRun(String runId) {
    if (!_timerOpen || _runId != null || runId.isEmpty) return;
    _runId = runId;
  }

  /// El reproductor confirmó que el audio de [runId] avanzó: ahora sí la
  /// persona está meditando.
  void onPlaybackConfirmed(String runId) {
    if (!_timerOpen || _sittingStarted || _runId != runId) return;
    _sittingStarted = true;
    unawaited(_sendSitting(runId));
  }

  Future<void> _sendSitting(String runId) async {
    for (var attempt = 0; attempt < sittingAttempts; attempt++) {
      if (!_alive || !_timerOpen || _runId != runId) return;
      if (_entry == null && !await _ensureClock()) {
        if (attempt + 1 < sittingAttempts) {
          await Future<void>.delayed(retryDelay);
        }
        continue;
      }
      if (!_alive || !_timerOpen || _runId != runId) return;
      final entry = _entryId;
      _holding = true;
      try {
        final presence = await _repository.heartbeat(
          sessionId,
          entryId: entry,
          sitting: true,
          open: !_opened,
        );
        if (!_alive) return;
        if (entry == _entryId) _opened = true;
        _apply(presence);
        return;
      } catch (error) {
        if (!_alive) return;
        if (error is ApiRejectedError) {
          if (error.code != SocialErrorCode.closed) return;
          // El lugar se cerró: se estrena otra entrada y se reintenta ya.
          if (entry == _entryId) _rotateEntry();
          continue;
        }
        if (attempt + 1 < sittingAttempts) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
  }

  /// El reproductor avisó que la corrida [runId] venció antes de sonar.
  /// Se suelta el lugar y se avisa «La sesión ya terminó.».
  void onSyncExpired(String? runId) {
    if (!_timerOpen || runId == null || _runId != runId) return;
    _timerOpen = false;
    _notice = SessionRoomNotice.alreadyEnded;
    _joinClosed = true;
    _recompute(_clock.nowMs());
    _nextBeatAt = 0;
    notifyListeners();
    unawaited(_leave());
  }

  /// El inicio de la corrida [runId] falló: el lugar se suelta.
  void onStartFailed(String? runId) {
    if (!_timerOpen || runId == null || _runId != runId) return;
    _timerOpen = false;
    _recompute(_clock.nowMs());
    _nextBeatAt = 0;
    notifyListeners();
    unawaited(_leave());
  }

  /// La pantalla del temporizador se cerró. [outcome] dice por qué no sonó;
  /// `null` = sí se abrió el reproductor y ya se fue.
  Future<void> onTimerClosed(SessionTimerOutcome? outcome) async {
    if (!_timerOpen || _disposed) return;
    _timerOpen = false;
    _nextBeatAt = 0;
    if (outcome != null) {
      if (outcome == SessionTimerOutcome.tooLate) {
        _notice = SessionRoomNotice.ending;
        _joinClosed = true;
      }
      _recompute(_clock.nowMs());
      notifyListeners();
      await _leave();
      return;
    }
    var now = _clock.nowMs();
    if (now == null) {
      // La app pasó por segundo plano: se vuelve a pedir la hora.
      _busy = true;
      await _refresh(Duration.zero);
      if (!_alive) return;
      now = _clock.nowMs();
    }
    final session = _session;
    final finished =
        session != null &&
        (now != null
            ? now >= session.endMs - endGrace.inMilliseconds
            : session.phase == SocialSessionPhase.ended);
    if (finished) {
      // Meditó hasta el final: su lugar cuenta para el total.
      _set(SessionRoomStage.ended);
      notifyListeners();
      return;
    }
    // Salió antes: deja de contar.
    _recompute(now);
    notifyListeners();
    await _leave();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    // Salir de la sala suelta el lugar, salvo que la persona esté meditando.
    final entry = _entry;
    if (_holding && !_timerOpen && !_sittingDone && entry != null) {
      _leaves.add(sessionId, entry, endMs: _session?.endMs, account: _account);
    }
    super.dispose();
  }

  // Meditó hasta el final: ese lugar no se suelta al salir de la sala.
  bool get _sittingDone => _sittingStarted && _stage == SessionRoomStage.ended;
}
