// Historial local de un chat y sus reglas de mezcla (CM-15). Sin Flutter ni
// red: el controlador de sincronización lo alimenta y la pantalla lo lee.

import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_pending_item.dart';

/// Cómo va un mensaje que escribí y el servidor aún no confirma.
enum ChatPendingStatus {
  /// En fila o en camino.
  sending,

  /// No hubo respuesta clara, o el servidor lo rechazó: se puede reintentar
  /// con la misma llave mientras no pasen 24 horas.
  failed,
}

/// Un mensaje mío sin confirmar. Guarda su `clientKey`: un reintento con la
/// misma llave nunca crea un duplicado.
class ChatPendingMessage {
  const ChatPendingMessage({
    required this.clientKey,
    required this.body,
    required this.firstAttemptAt,
    this.status = ChatPendingStatus.sending,
    this.error,
  });

  final String clientKey;
  final String body;

  /// Primer intento de envío. Pasadas 24 horas la llave no se vuelve a usar.
  final DateTime firstAttemptAt;
  final ChatPendingStatus status;

  /// El rechazo del servidor, si lo hubo, para mostrar su motivo.
  final ApiRejectedError? error;

  /// Igual que los demás envíos pendientes (CM-45, CM-80): 24 horas desde el
  /// primer intento; si el reloj quedó antes de ese momento, se da por
  /// vencido.
  bool canRetryAt(DateTime now) {
    if (now.isBefore(firstAttemptAt)) return false;
    return now.difference(firstAttemptAt) < kSocialRetryWindow;
  }

  ChatPendingMessage withStatus(
    ChatPendingStatus status, {
    ApiRejectedError? error,
  }) => ChatPendingMessage(
    clientKey: clientKey,
    body: body,
    firstAttemptAt: firstAttemptAt,
    status: status,
    error: error,
  );
}

/// Historial en memoria de un grupo.
///
/// Reglas (CM-15):
/// - Los mensajes se guardan por `id`.
/// - Una copia que llega, por la respuesta de un envío o por un sondeo,
///   reemplaza a la local solo si su `syncSeq` es mayor.
/// - Un mensaje mío sin confirmar se empareja por `clientKey` con la copia
///   del servidor y desde entonces vive por `id`.
/// - El cursor nunca baja.
class ChatLog {
  final _byId = <String, SocialChatMessage>{};
  final _pending = <ChatPendingMessage>[];
  int? _cursor;
  List<SocialChatMessage>? _sorted;

  /// Punto de sincronización para el siguiente sondeo; nulo antes de cargar
  /// la última página.
  int? get cursor => _cursor;

  /// Hay mensajes más antiguos en el servidor que los cargados.
  bool hasMoreBefore = false;

  /// Mensajes confirmados, del más antiguo al más nuevo.
  List<SocialChatMessage> get messages => _sorted ??= List.unmodifiable(
    _byId.values.toList()..sort((a, b) => a.seq.compareTo(b.seq)),
  );

  /// Mis mensajes sin confirmar, en el orden en que los escribí.
  List<ChatPendingMessage> get pending => List.unmodifiable(_pending);

  bool get isEmpty => _byId.isEmpty;

  /// El `seq` más antiguo cargado, para pedir la página anterior.
  int? get oldestSeq => isEmpty ? null : messages.first.seq;

  /// El `seq` más nuevo cargado, para marcar como leído.
  int get newestSeq => isEmpty ? 0 : messages.last.seq;

  SocialChatMessage? find(String id) => _byId[id];

  ChatPendingMessage? findPending(String clientKey) {
    for (final item in _pending) {
      if (item.clientKey == clientKey) return item;
    }
    return null;
  }

  /// Mezcla una copia del servidor. Regresa si cambió algo.
  bool merge(SocialChatMessage incoming) {
    var changed = false;
    final key = incoming.clientKey;
    if (key != null) changed = removePending(key);
    final local = _byId[incoming.id];
    if (local != null && incoming.syncSeq <= local.syncSeq) return changed;
    _byId[incoming.id] = incoming;
    _sorted = null;
    return true;
  }

  bool mergeAll(Iterable<SocialChatMessage> incoming) {
    var changed = false;
    for (final message in incoming) {
      if (merge(message)) changed = true;
    }
    return changed;
  }

  /// Cambia una fila local sin tocar su `syncSeq` (por ejemplo, mi mensaje
  /// recién borrado mientras llega su lápida).
  void patch(
    String id,
    SocialChatMessage Function(SocialChatMessage message) change,
  ) {
    final local = _byId[id];
    if (local == null) return;
    _byId[id] = change(local);
    _sorted = null;
  }

  /// Sube el cursor; un valor menor o nulo no lo mueve.
  void advanceCursor(int? next) {
    if (next == null) return;
    final current = _cursor;
    if (current == null || next > current) _cursor = next;
  }

  void addPending(ChatPendingMessage item) {
    removePending(item.clientKey);
    _pending.add(item);
  }

  void updatePending(ChatPendingMessage item) {
    final index = _pending.indexWhere((p) => p.clientKey == item.clientKey);
    if (index >= 0) _pending[index] = item;
  }

  bool removePending(String clientKey) {
    final before = _pending.length;
    _pending.removeWhere((p) => p.clientKey == clientKey);
    return _pending.length != before;
  }

  /// Tira el historial confirmado y el cursor (`reset`, bloqueo o
  /// desbloqueo). Lo que escribí y aún no se confirma se conserva.
  void reset() {
    _byId.clear();
    _sorted = null;
    _cursor = null;
    hasMoreBefore = false;
  }
}
