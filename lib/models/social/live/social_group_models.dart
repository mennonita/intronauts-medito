// Modelos de los grupos y su chat (contrato K3 de
// `/medito/v1/community/groups`). La lectura es tolerante: un elemento con
// campos que faltan o con tipos raros se descarta en lugar de romper la lista.

import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/community_json.dart';
import 'package:medito/models/social/social_models.dart';

/// Tamaño máximo de un mensaje (el mismo que revisa el servidor).
const kChatMessageMaxLength = 2000;

/// 403 de la API cuando la cuenta no puede usar la comunidad.
const kSocialUnauthorizedCode = 'unauthorized';

/// Rechazos que quitan el acceso a lo que se ve: lo guardado en memoria se
/// borra en lugar de seguir a la vista (CM-2C-02, CM-2C-11).
const kSocialAccessLostCodes = {
  'not_group_member',
  'banned',
  'not_found',
  kSocialUnauthorizedCode,
};

/// El error dice que esta cuenta perdió el acceso.
bool isSocialAccessLost(Object error) =>
    error is ApiRejectedError && kSocialAccessLostCodes.contains(error.code);

/// Mensajes por página de historial (`before`) y de la última página.
const kChatPageSize = 50;

/// Mensajes por sondeo (`after`); el servidor acepta hasta 200.
const kChatPollPageSize = 200;

int _int(Object? value) => value is num ? value.toInt() : 0;

/// Un entero que llega como número o como texto de dígitos (`"12"`).
int? _wireInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

enum SocialGroupKind {
  sangha('sangha'),
  course('course'),
  general('general');

  const SocialGroupKind(this.wire);

  final String wire;

  static SocialGroupKind fromWire(Object? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return general;
  }
}

/// Un grupo de la comunidad con su chat.
class SocialGroup {
  const SocialGroup({
    required this.id,
    required this.name,
    this.description,
    this.kind = SocialGroupKind.general,
    this.sanghaName,
    this.needsCode = false,
    this.memberCount = 0,
    this.joined = false,
    this.unreadCount = 0,
    this.lastMessageAt,
  });

  final String id;
  final String name;
  final String? description;
  final SocialGroupKind kind;
  final String? sanghaName;

  /// `joinMode == "code"`: para entrar hay que escribir un código.
  final bool needsCode;
  final int memberCount;
  final bool joined;
  final int unreadCount;
  final DateTime? lastMessageAt;

  SocialGroup copyWith({bool? joined, int? unreadCount, int? memberCount}) =>
      SocialGroup(
        id: id,
        name: name,
        description: description,
        kind: kind,
        sanghaName: sanghaName,
        needsCode: needsCode,
        memberCount: memberCount ?? this.memberCount,
        joined: joined ?? this.joined,
        unreadCount: unreadCount ?? this.unreadCount,
        lastMessageAt: lastMessageAt,
      );

  static SocialGroup? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final name = jsonNonEmptyString(json['name']);
    if (id == null || name == null) return null;
    final sangha = json['sangha'];
    return SocialGroup(
      id: id,
      name: name,
      description: jsonNonEmptyString(json['description']),
      kind: SocialGroupKind.fromWire(json['kind']),
      sanghaName: sangha is Map ? jsonNonEmptyString(sangha['name']) : null,
      needsCode: json['joinMode'] == 'code',
      memberCount: _int(json['memberCount']),
      joined: jsonBool(json['joined']),
      unreadCount: _int(json['unreadCount']),
      lastMessageAt: jsonDate(json['lastMessageAt']),
    );
  }
}

/// Estado de un mensaje para un miembro. `held` llega como `removed`.
enum SocialMessageStatus {
  visible('visible'),
  removed('removed'),
  deleted('deleted');

  const SocialMessageStatus(this.wire);

  final String wire;

  static SocialMessageStatus? fromWire(Object? value) {
    for (final status in values) {
      if (status.wire == value) return status;
    }
    return null;
  }
}

/// Un mensaje del chat. El cuerpo viene vacío salvo que sea `visible` y no
/// sea de alguien que bloqueé. Una lápida (`deleted`) ya no tiene autor.
class SocialChatMessage {
  const SocialChatMessage({
    required this.id,
    required this.seq,
    required this.syncSeq,
    required this.createdAt,
    this.author,
    this.body = '',
    this.status = SocialMessageStatus.visible,
    this.mine = false,
    this.clientKey,
    this.blockedByMe = false,
  });

  final String id;

  /// Orden dentro del chat.
  final int seq;

  /// Orden del último cambio (CM-15): una copia con `syncSeq` mayor es más
  /// nueva que la local.
  final int syncSeq;
  final SocialAuthor? author;
  final String body;
  final DateTime createdAt;
  final SocialMessageStatus status;
  final bool mine;

  /// Solo en mis mensajes: la llave con la que lo envié.
  final String? clientKey;
  final bool blockedByMe;

  /// Si se puede leer el texto.
  bool get hasText => status == SocialMessageStatus.visible && !blockedByMe;

  /// La misma fila ya borrada por mí, mientras llega la lápida del servidor.
  SocialChatMessage asDeleted() => SocialChatMessage(
    id: id,
    seq: seq,
    syncSeq: syncSeq,
    createdAt: createdAt,
    status: SocialMessageStatus.deleted,
    mine: mine,
    clientKey: clientKey,
  );

  static SocialChatMessage? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final seq = _wireInt(json['seq']);
    final syncSeq = _wireInt(json['syncSeq']);
    final createdAt = jsonDate(json['createdAt']);
    final status = SocialMessageStatus.fromWire(json['status']);
    if (id == null ||
        seq == null ||
        syncSeq == null ||
        createdAt == null ||
        status == null) {
      return null;
    }
    final blocked = jsonBool(json['blockedByMe']);
    final readable = status == SocialMessageStatus.visible && !blocked;
    return SocialChatMessage(
      id: id,
      seq: seq,
      syncSeq: syncSeq,
      author: SocialAuthor.tryParse(json['author']),
      // Aunque el servidor mandara texto de más, lo oculto nunca se guarda.
      body: readable ? jsonString(json['body']) ?? '' : '',
      createdAt: createdAt,
      status: status,
      mine: jsonBool(json['mine']),
      clientKey: jsonNonEmptyString(json['clientKey']),
      blockedByMe: blocked,
    );
  }
}

/// Respuesta de `GET /groups/:id/messages`.
class SocialChatPage {
  const SocialChatPage({
    this.reset = false,
    this.messages = const [],
    this.cursor,
    this.hasMore = false,
    this.hasMoreBefore = false,
    this.archived = false,
    this.memberCount,
    this.lastSeq = 0,
    this.unreadCount,
    this.serverNow,
  });

  /// El cursor quedó atrás de lo purgado: hay que tirar el historial local y
  /// recargar la última página (CM-15).
  const SocialChatPage.reset() : this(reset: true);

  final bool reset;
  final List<SocialChatMessage> messages;

  /// Punto de sincronización para el siguiente `after`; nulo en `before`.
  final int? cursor;

  /// Quedan cambios después de esta página: el siguiente sondeo va de inmediato.
  final bool hasMore;

  /// Hay mensajes más antiguos que los de esta página.
  final bool hasMoreBefore;
  final bool archived;
  final int? memberCount;
  final int lastSeq;
  final int? unreadCount;
  final DateTime? serverNow;

  factory SocialChatPage.fromJson(Map<String, dynamic> json) {
    if (json['reset'] == true) return const SocialChatPage.reset();
    final group = json['group'];
    return SocialChatPage(
      messages: [
        for (final raw in jsonObjectList(json['messages']))
          ?SocialChatMessage.tryParse(raw),
      ],
      cursor: _wireInt(json['cursor']),
      hasMore: jsonBool(json['hasMore']),
      hasMoreBefore: jsonBool(json['hasMoreBefore']),
      archived: group is Map && group['status'] == 'archived',
      memberCount: group is Map ? _wireInt(group['memberCount']) : null,
      lastSeq: group is Map ? _int(group['lastSeq']) : 0,
      unreadCount: _wireInt(json['unreadCount']),
      serverNow: jsonDate(json['serverNow']),
    );
  }
}
