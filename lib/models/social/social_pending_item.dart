import 'package:medito/models/community/community_json.dart';

/// Ventana común para reintentar un envío con la misma llave (CM-45). El
/// servidor guarda la llave una hora más para cubrir diferencias de reloj.
const kSocialRetryWindow = Duration(hours: 24);

/// Qué se estaba creando.
enum SocialPendingKind {
  post('post'),
  comment('comment'),
  intention('intention'),
  question('question');

  const SocialPendingKind(this.wire);

  final String wire;

  static SocialPendingKind? fromWire(Object? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }
}

/// Algo que la persona escribió y que no se pudo confirmar con el servidor
/// (sin red, tiempo agotado, error del servidor). Guarda su `clientKey`: un
/// reintento con la misma llave nunca crea un duplicado.
class SocialPendingItem {
  const SocialPendingItem({
    required this.clientKey,
    required this.kind,
    required this.body,
    required this.firstAttemptAt,
    this.parentId,
    this.intentionKind,
    this.anonymous = false,
    this.shareMode,
    this.owner,
  });

  final String clientKey;
  final SocialPendingKind kind;
  final String body;

  /// Primer intento de envío. Pasadas 24 horas la llave no se vuelve a usar.
  final DateTime firstAttemptAt;

  /// Publicación a la que pertenece un comentario.
  final String? parentId;

  /// Solo intenciones: `intention` o `dedication`.
  final String? intentionKind;
  final bool anonymous;

  /// Solo preguntas: modo de publicación elegido.
  final String? shareMode;

  /// Cuenta del servidor que lo escribió. Otra cuenta en el mismo teléfono
  /// nunca lo ve ni lo reenvía (CM-64).
  final String? owner;

  SocialPendingItem ownedBy(String? account) => SocialPendingItem(
    clientKey: clientKey,
    kind: kind,
    body: body,
    firstAttemptAt: firstAttemptAt,
    parentId: parentId,
    intentionKind: intentionKind,
    anonymous: anonymous,
    shareMode: shareMode,
    owner: account,
  );

  /// Si todavía se puede reintentar con la misma llave. Si el reloj quedó
  /// antes del primer intento (se atrasó), no hay forma de saber cuánto
  /// pasó: se trata como vencido y solo se ofrece copiar o descartar
  /// (CM-80).
  bool canRetryAt(DateTime now) {
    if (now.isBefore(firstAttemptAt)) return false;
    return now.difference(firstAttemptAt) < kSocialRetryWindow;
  }

  Map<String, dynamic> toJson() => {
    'clientKey': clientKey,
    'kind': kind.wire,
    'body': body,
    'firstAttemptAt': firstAttemptAt.toUtc().toIso8601String(),
    'parentId': ?parentId,
    'intentionKind': ?intentionKind,
    'anonymous': anonymous,
    'shareMode': ?shareMode,
    'owner': ?owner,
  };

  static SocialPendingItem? tryParse(Map<String, dynamic> json) {
    final clientKey = jsonNonEmptyString(json['clientKey']);
    final kind = SocialPendingKind.fromWire(json['kind']);
    final body = jsonString(json['body']);
    final firstAttemptAt = jsonDate(json['firstAttemptAt']);
    if (clientKey == null ||
        kind == null ||
        body == null ||
        firstAttemptAt == null) {
      return null;
    }
    return SocialPendingItem(
      clientKey: clientKey,
      kind: kind,
      body: body,
      firstAttemptAt: firstAttemptAt,
      parentId: jsonNonEmptyString(json['parentId']),
      intentionKind: jsonNonEmptyString(json['intentionKind']),
      anonymous: jsonBool(json['anonymous']),
      shareMode: jsonNonEmptyString(json['shareMode']),
      owner: jsonNonEmptyString(json['owner']),
    );
  }
}
