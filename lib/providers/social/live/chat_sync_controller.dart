import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/chat_log.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_error_code.dart';
import 'package:medito/providers/social/live/social_groups_provider.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/live/social_groups_repository.dart';
import 'package:medito/utils/logger.dart';
import 'package:uuid/uuid.dart';

/// Cada cuánto se sondea mientras hay movimiento.
const kChatActiveCadence = Duration(milliseconds: 2500);

/// Cada cuánto se sondea cuando el chat lleva rato quieto.
const kChatIdleCadence = Duration(seconds: 5);

/// Sondeos seguidos sin novedades (unos 30 s) para pasar a la cadencia lenta.
const kChatIdleAfterPolls = 12;

/// Esperas tras fallos seguidos; a cada una se le suma hasta 20 % al azar.
const kChatBackoff = [
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 20),
  Duration(seconds: 30),
];

/// Espera antes de avisar al servidor hasta dónde leí.
const kChatReadDebounce = Duration(seconds: 2);

/// Rechazos que detienen la sincronización: ya no hay nada que leer aquí.
const _stopCodes = {
  SocialErrorCode.notGroupMember,
  SocialErrorCode.closed,
  SocialErrorCode.banned,
  SocialErrorCode.notFound,
  SocialErrorCode.nameRequired,
  SocialErrorCode.rulesRequired,
  kSocialUnauthorizedCode,
};

/// Cambios guardados de mensajes aún no cargados; más que esto recarga.
const kChatDeferredLimit = 500;

/// Número al azar en [0, 1) para repartir los reintentos; las pruebas lo fijan.
final chatJitterProvider = Provider<double Function()>((ref) {
  final random = math.Random();
  return random.nextDouble;
});

/// Llave nueva para cada mensaje que se escribe; las pruebas la fijan.
final chatClientKeyProvider = Provider<String Function()>(
  (ref) => const Uuid().v4,
);

/// Lo que la pantalla del chat dibuja.
class ChatState {
  const ChatState({
    this.loading = false,
    this.loadFailed = false,
    this.reconnecting = false,
    this.messages = const [],
    this.pending = const [],
    this.hasMoreBefore = false,
    this.loadingOlder = false,
    this.olderFailed = false,
    this.stopCode,
    this.memberCount,
  });

  /// Aún no llega la última página.
  final bool loading;

  /// La última página falló; se reintenta sola.
  final bool loadFailed;

  /// Varios sondeos seguidos fallaron; se sigue reintentando.
  final bool reconnecting;

  /// Mensajes confirmados, del más antiguo al más nuevo.
  final List<SocialChatMessage> messages;

  /// Mis mensajes sin confirmar, en el orden en que los escribí.
  final List<ChatPendingMessage> pending;
  final bool hasMoreBefore;
  final bool loadingOlder;
  final bool olderFailed;

  /// Código del rechazo que detuvo la sincronización (`not_group_member`,
  /// `closed`, `banned`…); nulo mientras funciona.
  final String? stopCode;
  final int? memberCount;

  bool get stopped => stopCode != null;
}

/// Sincronización del chat de un grupo por sondeo corto (K5, pieza H3).
///
/// - Al abrir carga la última página y toma su cursor.
/// - Un solo sondeo a la vez; el cursor nunca baja; una página llena dispara
///   el siguiente sondeo de inmediato.
/// - 2.5 s con movimiento y 5 s en calma; en pausa cuando la pantalla no se
///   ve o la app está en segundo plano; sondeo inmediato al volver y al
///   enviar.
/// - Los fallos esperan 5, 10, 20 y 30 s. `not_group_member`, `closed` y
///   `banned` detienen todo con un aviso.
/// - `reset` del servidor y cualquier bloqueo o desbloqueo tiran el
///   historial local y recargan la última página (CM-15, CM-35).
/// - Cada respuesta se descarta si la generación social cambió (CM-36).
///
/// El historial vive solo en memoria. El proveedor no se destruye al cerrar
/// la pantalla: queda en pausa y al volver se pone al día desde su cursor.
final chatSyncControllerProvider =
    NotifierProvider.family<ChatSyncController, ChatState, String>(
      ChatSyncController.new,
    );

class ChatSyncController extends Notifier<ChatState> {
  ChatSyncController(this.groupId);

  final String groupId;

  ChatLog _log = ChatLog();

  /// Cambios que trajo un sondeo para mensajes más antiguos que lo cargado.
  /// Se aplican sobre cada página de historial que llegue, para que una
  /// página pedida antes no reviva lo que ya se retiró (CM-2C-01).
  final _deferred = <String, SocialChatMessage>{};

  /// Sube con cada petición de mensajes y con cada recarga: la respuesta de
  /// una petición vieja se descarta.
  int _ticket = 0;

  /// Sube cada vez que se tira el historial: una página de historial pedida
  /// antes ya no encaja.
  int _history = 0;
  bool _active = false;
  bool _atBottom = true;
  bool _loaded = false;
  // `closed` ya hizo su única recarga final (CM-2C-R3-05).
  bool _closedReloaded = false;
  bool _inFlight = false;
  bool _pollAgain = false;
  bool _loadingOlder = false;
  bool _olderFailed = false;
  int _failures = 0;
  int _quietPolls = 0;
  int _readSeq = 0;
  int? _memberCount;
  String? _stopCode;

  /// Falso mientras `build` corre: ahí no se puede cambiar el estado.
  bool _ready = false;
  Timer? _pollTimer;
  Timer? _readTimer;
  Future<void> _sendTail = Future<void>.value();

  SocialGroupsRepository get _repository =>
      ref.read(socialGroupsRepositoryProvider);

  DateTime _now() => ref.read(socialClockProvider)();

  @override
  ChatState build() {
    // Otra cuenta o salida de la comunidad: todo empieza vacío y en pausa
    // (CM-36). Solo una pantalla de la cuenta nueva lo vuelve a activar.
    ref.watch(socialGenerationProvider);
    _ready = false;
    _active = false;
    _atBottom = true;
    _ticket++;
    _history++;
    _log = ChatLog();
    _deferred.clear();
    _loaded = false;
    _inFlight = false;
    _pollAgain = false;
    _loadingOlder = false;
    _olderFailed = false;
    _failures = 0;
    _quietPolls = 0;
    _readSeq = 0;
    _memberCount = null;
    _stopCode = null;
    _closedReloaded = false;
    _sendTail = Future<void>.value();
    ref.listen(socialBlockEpochProvider, (previous, next) {
      if (_ready && previous != next) _reload();
    });
    ref.onDispose(() {
      _ticket++;
      _pollTimer?.cancel();
      _readTimer?.cancel();
    });
    _ready = true;
    return const ChatState(loading: true);
  }

  // ---- Lo que la pantalla avisa ----

  /// La pantalla se ve y la app está al frente (`true`) o no (`false`).
  /// En pausa no se sondea; al volver se sondea de inmediato.
  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    if (!active) {
      _pollTimer?.cancel();
      _pollTimer = null;
      _readTimer?.cancel();
      _readTimer = null;
      return;
    }
    _resume();
  }

  void _resume() {
    if (!_active) return;
    if (_stopCode != null) {
      // Al volver a abrir se pregunta de nuevo: el acceso pudo volver.
      _stopCode = null;
      _closedReloaded = false;
      _reload();
      return;
    }
    _quietPolls = 0;
    if (!_loaded) {
      if (!_inFlight) unawaited(_loadLatest());
    } else {
      _pollNow();
      _maybeMarkRead();
    }
  }

  /// La lista está (o no) en el último mensaje.
  void setAtBottom(bool atBottom) {
    if (_atBottom == atBottom) return;
    _atBottom = atBottom;
    _maybeMarkRead();
  }

  // ---- Sondeo ----

  bool _isCurrent(int ticket, int generation) =>
      ticket == _ticket && ref.isSocialCurrent(generation);

  Duration get _cadence => _quietPolls >= kChatIdleAfterPolls
      ? kChatIdleCadence
      : kChatActiveCadence;

  void _schedule(Duration delay) {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (!_active || _stopCode != null) return;
    _pollTimer = Timer(delay, _tick);
  }

  void _tick() {
    _pollTimer = null;
    if (!_active || _stopCode != null || _inFlight) return;
    unawaited(_loaded ? _poll() : _loadLatest());
  }

  /// Sondea ya; si hay uno en camino, el siguiente sale en cuanto termine.
  void _pollNow() {
    _quietPolls = 0;
    if (!_active || _stopCode != null || !_loaded) return;
    if (_inFlight) {
      _pollAgain = true;
      return;
    }
    _pollTimer?.cancel();
    _pollTimer = null;
    unawaited(_poll());
  }

  Future<void> _loadLatest() async {
    final ticket = ++_ticket;
    final generation = ref.socialGeneration;
    _pollTimer?.cancel();
    _pollTimer = null;
    _inFlight = true;
    _pollAgain = false;
    final SocialChatPage page;
    try {
      page = await _repository.fetchMessages(groupId);
      if (page.reset) throw const UnknownError();
    } catch (e) {
      if (!_isCurrent(ticket, generation)) return;
      _inFlight = false;
      _onFailure(e);
      return;
    }
    if (!_isCurrent(ticket, generation)) return;
    _inFlight = false;
    _failures = 0;
    _log.mergeAll(page.messages);
    _log.advanceCursor(
      page.cursor ??
          page.messages.fold<int>(0, (top, m) => math.max(top, m.syncSeq)),
    );
    _log.hasMoreBefore = page.hasMoreBefore;
    _loaded = true;
    _memberCount = page.memberCount ?? _memberCount;
    // Sin pendientes de lectura no hace falta avisar al abrir.
    if (page.unreadCount == 0) _readSeq = _log.newestSeq;
    if (page.archived) {
      _stop(SocialErrorCode.closed);
      return;
    }
    _emit();
    _maybeMarkRead();
    _schedule(page.hasMore || _pollAgain ? Duration.zero : _cadence);
  }

  Future<void> _poll() async {
    if (_inFlight || !_active || _stopCode != null) return;
    final cursor = _log.cursor;
    if (!_loaded || cursor == null) return _loadLatest();
    final ticket = ++_ticket;
    final generation = ref.socialGeneration;
    _inFlight = true;
    _pollAgain = false;
    final SocialChatPage page;
    try {
      page = await _repository.fetchMessages(
        groupId,
        after: cursor,
        limit: kChatPollPageSize,
      );
    } catch (e) {
      if (!_isCurrent(ticket, generation)) return;
      _inFlight = false;
      _onFailure(e);
      return;
    }
    if (!_isCurrent(ticket, generation)) return;
    _inFlight = false;
    if (page.reset) {
      // El cursor quedó atrás de lo purgado (CM-15).
      _reload();
      return;
    }
    final recovered = _failures > 0;
    _failures = 0;
    // Un cambio en un mensaje más antiguo que lo cargado (p. ej. un retiro)
    // no se agrega: dejaría un hueco en la lista. La página anterior lo
    // traerá ya con su estado vigente.
    // Se guarda para aplicarlo sobre esa página cuando llegue (CM-2C-01).
    final oldest = _log.hasMoreBefore ? _log.oldestSeq : null;
    final visible = <SocialChatMessage>[];
    for (final message in page.messages) {
      if (oldest == null ||
          message.seq >= oldest ||
          _log.find(message.id) != null) {
        visible.add(message);
      } else {
        _defer(message);
      }
    }
    if (_deferred.length > kChatDeferredLimit) {
      _reload();
      return;
    }
    final changed = _log.mergeAll(visible);
    _log.advanceCursor(page.cursor);
    final advanced = (_log.cursor ?? 0) > cursor;
    final members = page.memberCount;
    final membersChanged = members != null && members != _memberCount;
    if (membersChanged) _memberCount = members;
    _quietPolls = changed ? 0 : _quietPolls + 1;
    if (page.archived) {
      _stop(SocialErrorCode.closed);
      return;
    }
    if (changed || recovered || membersChanged) _emit();
    if (changed) _maybeMarkRead();
    // Una página llena solo adelanta el siguiente sondeo si el cursor avanzó.
    final immediate = (page.hasMore && advanced) || _pollAgain;
    _schedule(immediate ? Duration.zero : _cadence);
  }

  void _onFailure(Object error) {
    Duration? wait;
    if (error is ApiRejectedError) {
      if (_stopCodes.contains(error.code)) {
        _stop(error.code, error: error);
        return;
      }
      ref.read(socialActionsProvider).noteRejection(error);
      final seconds = error.retryAfterSeconds;
      if (seconds != null && seconds > 0) wait = Duration(seconds: seconds);
    } else {
      AppLogger.w('SOCIAL', 'Chat sync failed: $error');
    }
    _failures++;
    final base = kChatBackoff[math.min(_failures, kChatBackoff.length) - 1];
    final jitter = ref.read(chatJitterProvider)().clamp(0.0, 1.0);
    var delay = base + base * (0.2 * jitter);
    if (wait != null && wait > delay) delay = wait;
    _emit();
    _schedule(delay);
  }

  void _defer(SocialChatMessage message) {
    final known = _deferred[message.id];
    if (known == null || message.syncSeq > known.syncSeq) {
      _deferred[message.id] = message;
    }
  }

  void _stop(String code, {ApiRejectedError? error}) {
    _stopCode = code;
    // Lo que esté en camino (sondeo o página anterior) ya no se muestra
    // (CM-2C-17).
    _ticket++;
    _history++;
    _inFlight = false;
    _pollAgain = false;
    _loadingOlder = false;
    final reloadClosed = code == SocialErrorCode.closed && !_closedReloaded;
    if (code != SocialErrorCode.closed || reloadClosed) {
      // No queda nada viejo en pantalla ni en memoria: un mensaje retirado
      // después del cierre no debe seguir visible (CM-2C-R3-05).
      _log.reset();
      _deferred.clear();
      _loaded = false;
      _olderFailed = false;
      _failures = 0;
      _readSeq = 0;
    }
    _pollTimer?.cancel();
    _pollTimer = null;
    _readTimer?.cancel();
    _readTimer = null;
    if (error != null) ref.read(socialActionsProvider).noteRejection(error);
    // La lista de grupos ya no refleja lo que dice el servidor.
    if (ref.exists(socialGroupsProvider)) {
      unawaited(ref.read(socialGroupsProvider.notifier).refresh());
    }
    _emit();
    if (reloadClosed) {
      _closedReloaded = true;
      unawaited(_loadClosed());
    }
  }

  /// Grupo cerrado: una sola recarga de la última página, con el estado
  /// vigente de cada mensaje, y ya no se sondea. Si el servidor ya no deja
  /// leer, el chat queda vacío.
  Future<void> _loadClosed() async {
    final ticket = ++_ticket;
    final generation = ref.socialGeneration;
    try {
      final page = await _repository.fetchMessages(groupId);
      if (!_isCurrent(ticket, generation) ||
          _stopCode != SocialErrorCode.closed ||
          page.reset) {
        return;
      }
      _log.mergeAll(page.messages);
      _log.hasMoreBefore = false;
      _loaded = true;
      _emit();
    } catch (e) {
      if (!_isCurrent(ticket, generation)) return;
      AppLogger.w('SOCIAL', 'Closed chat reload failed: $e');
    }
  }

  /// Tira el historial local y recarga la última página (`reset`, bloqueo o
  /// desbloqueo). Lo que está en camino ya no sirve. En pausa, la recarga
  /// espera a que la pantalla vuelva.
  void _reload() {
    _ticket++;
    _history++;
    _inFlight = false;
    _pollAgain = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _log.reset();
    _deferred.clear();
    _loaded = false;
    _loadingOlder = false;
    _olderFailed = false;
    _failures = 0;
    _readSeq = 0;
    _emit();
    if (_active && _stopCode == null) unawaited(_loadLatest());
  }

  // ---- Historial ----

  /// Pide la página anterior a lo cargado. No mueve el cursor.
  Future<void> loadOlder() async {
    final before = _log.oldestSeq;
    if (_loadingOlder ||
        !_loaded ||
        !_log.hasMoreBefore ||
        _stopCode != null ||
        before == null) {
      return;
    }
    final history = _history;
    final generation = ref.socialGeneration;
    bool current() => history == _history && ref.isSocialCurrent(generation);
    _loadingOlder = true;
    _olderFailed = false;
    _emit();
    try {
      final page = await _repository.fetchMessages(
        groupId,
        before: before,
        limit: kChatPageSize,
      );
      if (!current()) return;
      _loadingOlder = false;
      _log.mergeAll(page.messages);
      _log.hasMoreBefore = page.hasMoreBefore && page.messages.isNotEmpty;
      // Lo que cambió mientras la página venía en camino gana (CM-2C-01).
      final top = _log.oldestSeq;
      final reached = [
        for (final message in _deferred.values)
          if (!_log.hasMoreBefore || (top != null && message.seq >= top))
            message,
      ];
      for (final message in reached) {
        _deferred.remove(message.id);
      }
      _log.mergeAll(reached);
      _emit();
    } catch (e) {
      if (!current()) return;
      _loadingOlder = false;
      if (e is ApiRejectedError && _stopCodes.contains(e.code)) {
        _stop(e.code, error: e);
        return;
      }
      _olderFailed = true;
      _emit();
    }
  }

  // ---- Envíos ----

  /// Agrega el mensaje al instante con una llave nueva y lo envía. La copia
  /// del servidor lo reemplaza, llegue por la respuesta o por un sondeo.
  void send(String text) {
    final body = text.trim();
    if (body.isEmpty || _stopCode != null) return;
    final item = ChatPendingMessage(
      clientKey: ref.read(chatClientKeyProvider)(),
      body: body,
      firstAttemptAt: _now(),
    );
    _log.addPending(item);
    _quietPolls = 0;
    _emit();
    _enqueue(item.clientKey);
  }

  /// «Reintentar»: la misma llave, mientras no pasen 24 horas desde el
  /// primer intento. Vencido el plazo la llave no se vuelve a mandar: solo
  /// queda copiar el texto o descartarlo (CM-45).
  void retry(String clientKey) {
    final item = _log.findPending(clientKey);
    if (item == null ||
        item.status == ChatPendingStatus.sending ||
        _stopCode != null) {
      return;
    }
    if (!item.canRetryAt(_now())) {
      _emit();
      return;
    }
    _log.updatePending(item.withStatus(ChatPendingStatus.sending));
    _emit();
    _enqueue(clientKey);
  }

  /// «Descartar» un mensaje que no se pudo enviar.
  void discard(String clientKey) {
    final item = _log.findPending(clientKey);
    if (item == null || item.status == ChatPendingStatus.sending) return;
    _log.removePending(clientKey);
    _emit();
  }

  /// Los envíos salen de uno en uno, en el orden en que se escribieron.
  void _enqueue(String clientKey) {
    final generation = ref.socialGeneration;
    _sendTail = _sendTail.then((_) => _attempt(clientKey, generation));
  }

  void _failPending(String clientKey, {ApiRejectedError? error}) {
    final item = _log.findPending(clientKey);
    if (item == null) return;
    _log.updatePending(item.withStatus(ChatPendingStatus.failed, error: error));
  }

  Future<void> _attempt(String clientKey, int generation) async {
    if (!ref.isSocialCurrent(generation)) return;
    final item = _log.findPending(clientKey);
    // Ya lo confirmó un sondeo, o se descartó.
    if (item == null) return;
    if (_stopCode != null || !item.canRetryAt(_now())) {
      _failPending(clientKey);
      _emit();
      return;
    }
    final history = _history;
    try {
      final message = await _repository.sendMessage(
        groupId,
        body: item.body,
        clientKey: clientKey,
      );
      if (!ref.isSocialCurrent(generation)) return;
      // `null`: era el reintento de algo que ya borré; no se recrea (CM-30).
      // Si el historial se tiró mientras tanto, la recarga lo trae.
      if (message != null && history == _history && _stopCode == null) {
        _log.merge(message);
      }
      _log.removePending(clientKey);
      _emit();
      _pollNow();
    } on ApiRejectedError catch (e) {
      if (!ref.isSocialCurrent(generation)) return;
      _failPending(clientKey, error: e);
      if (_stopCodes.contains(e.code)) {
        _stop(e.code, error: e);
        return;
      }
      ref.read(socialActionsProvider).noteRejection(e);
      _emit();
    } catch (e) {
      AppLogger.w('SOCIAL', 'Chat send left pending: $e');
      if (!ref.isSocialCurrent(generation)) return;
      // Sin respuesta clara: si sí llegó, el siguiente sondeo lo trae con su
      // llave y quita este pendiente.
      _failPending(clientKey);
      _emit();
    }
  }

  /// Borra un mensaje mío. Lanza el error para que la pantalla lo muestre.
  Future<void> deleteMessage(String messageId) async {
    final generation = ref.socialGeneration;
    final history = _history;
    await _repository.deleteMessage(groupId, messageId);
    if (!ref.isSocialCurrent(generation)) return;
    if (history == _history) {
      // Su lápida llega con el siguiente sondeo; mientras, se ve borrado.
      _log.patch(messageId, (m) => m.asDeleted());
      _emit();
    }
    _pollNow();
  }

  // ---- Leídos ----

  void _maybeMarkRead() {
    if (!_active || !_atBottom || !_loaded || _stopCode != null) return;
    if (_log.newestSeq <= _readSeq) return;
    if (_readTimer?.isActive ?? false) return;
    _readTimer = Timer(kChatReadDebounce, () => unawaited(_sendRead()));
  }

  Future<void> _sendRead() async {
    _readTimer = null;
    if (!_active || !_atBottom || !_loaded || _stopCode != null) return;
    final seq = _log.newestSeq;
    if (seq <= _readSeq) return;
    final generation = ref.socialGeneration;
    final history = _history;
    try {
      final unread = await _repository.markRead(groupId, seq);
      if (!ref.isSocialCurrent(generation)) return;
      if (history == _history && seq > _readSeq) _readSeq = seq;
      if (ref.exists(socialGroupsProvider)) {
        ref.read(socialGroupsProvider.notifier).setUnread(groupId, unread);
      }
      // Llegó algo más mientras se avisaba.
      _maybeMarkRead();
    } catch (e) {
      // Se vuelve a intentar con el siguiente mensaje o al volver al final.
      AppLogger.d('SOCIAL', 'Chat read mark failed: $e');
    }
  }

  // ---- Estado ----

  void _emit() {
    state = ChatState(
      loading: !_loaded && _stopCode == null,
      loadFailed: !_loaded && _failures > 0,
      reconnecting: _loaded && _failures >= 2,
      messages: _log.messages,
      pending: _log.pending,
      hasMoreBefore: _log.hasMoreBefore,
      loadingOlder: _loadingOlder,
      olderFailed: _olderFailed,
      stopCode: _stopCode,
      memberCount: _memberCount,
    );
  }
}
