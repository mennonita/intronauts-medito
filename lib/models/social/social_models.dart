// Modelos de la comunidad social (muro, intenciones, preguntas, perfil).
//
// Siguen el contrato K3 de `/medito/v1/community/*`. La lectura es tolerante:
// un elemento con campos que faltan o con tipos raros se descarta en lugar de
// romper toda la lista.

import 'package:medito/models/community/community_json.dart';

int _jsonInt(Object? value) => value is num ? value.toInt() : 0;

/// Quién escribió algo. `staff` = insignia «Equipo», la pone el servidor.
class SocialAuthor {
  const SocialAuthor({
    required this.id,
    required this.name,
    this.verified = false,
    this.staff = false,
  });

  final String id;
  final String name;
  final bool verified;
  final bool staff;

  static SocialAuthor? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = jsonNonEmptyString(json['id']);
    final name = jsonNonEmptyString(json['name']);
    if (id == null || name == null) return null;
    return SocialAuthor(
      id: id,
      name: name,
      verified: jsonBool(json['verified']),
      staff: jsonBool(json['staff']),
    );
  }
}

enum SocialSanctionKind { muted, banned }

/// Sanción vigente de la persona en esta comunidad.
class SocialSanction {
  const SocialSanction({required this.kind, this.until, this.reason});

  final SocialSanctionKind kind;

  /// Solo para `muted`: hasta cuándo.
  final DateTime? until;
  final String? reason;

  static SocialSanction? tryParse(Object? json) {
    if (json is! Map) return null;
    return switch (json['kind']) {
      'banned' => const SocialSanction(kind: SocialSanctionKind.banned),
      'muted' => SocialSanction(
        kind: SocialSanctionKind.muted,
        until: jsonDate(json['until'])?.toLocal(),
        reason: jsonNonEmptyString(json['reason']),
      ),
      _ => null,
    };
  }
}

/// Sesión de «Meditar juntos» que está por empezar o en curso.
class SocialLiveSession {
  const SocialLiveSession({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.phase,
  });

  final String id;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;

  /// `upcoming`, `lobby`, `live` o `ended`.
  final String phase;

  bool get isLobbyOrLive => phase == 'lobby' || phase == 'live';

  static SocialLiveSession? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = jsonNonEmptyString(json['id']);
    final startsAt = jsonDate(json['startsAt']);
    final endsAt = jsonDate(json['endsAt']);
    if (id == null || startsAt == null || endsAt == null) return null;
    return SocialLiveSession(
      id: id,
      title: jsonString(json['title']) ?? '',
      startsAt: startsAt.toLocal(),
      endsAt: endsAt.toLocal(),
      phase: jsonString(json['phase']) ?? 'upcoming',
    );
  }
}

/// `GET /community/me`: el perfil de comunidad de quien usa la app.
class SocialProfile {
  const SocialProfile({
    this.registered = false,
    this.name,
    this.verified = false,
    this.memberCode,
    this.nameLocked = false,
    this.canChangeNameAt,
    this.entryCodeRequired = false,
    this.rulesText = '',
    this.sanction,
    this.unreadGroups = 0,
    this.answeredUnseen = 0,
    this.liveSession,
    this.serverNow,
  });

  final bool registered;
  final String? name;
  final bool verified;

  /// Código de 8 caracteres que solo ven la persona y el equipo.
  final String? memberCode;
  final bool nameLocked;

  /// Desde cuándo puede volver a cambiar su nombre; `null` = ya puede.
  final DateTime? canChangeNameAt;
  final bool entryCodeRequired;
  final String rulesText;
  final SocialSanction? sanction;
  final int unreadGroups;
  final int answeredUnseen;
  final SocialLiveSession? liveSession;
  final DateTime? serverNow;

  bool get isBanned => sanction?.kind == SocialSanctionKind.banned;

  bool get isMuted => sanction?.kind == SocialSanctionKind.muted;

  /// Si el silencio sigue vigente a esta hora. Un silencio sin fecha dura
  /// hasta que moderación lo quite (CM-74).
  bool isMutedAt(DateTime now) {
    if (!isMuted) return false;
    final until = sanction?.until;
    return until == null || until.isAfter(now);
  }

  /// Copia con las respuestas marcadas como vistas: `GET /questions?scope=
  /// mine` las marca en el servidor (CM-75).
  SocialProfile withAnswersSeen() => SocialProfile(
    registered: registered,
    name: name,
    verified: verified,
    memberCode: memberCode,
    nameLocked: nameLocked,
    canChangeNameAt: canChangeNameAt,
    entryCodeRequired: entryCodeRequired,
    rulesText: rulesText,
    sanction: sanction,
    unreadGroups: unreadGroups,
    answeredUnseen: 0,
    liveSession: liveSession,
    serverNow: serverNow,
  );

  /// Punto en la entrada de Explorar: grupos sin leer, respuestas sin ver o
  /// una sesión con la sala abierta o en curso.
  bool get hasNews =>
      unreadGroups > 0 ||
      answeredUnseen > 0 ||
      (liveSession?.isLobbyOrLive ?? false);

  factory SocialProfile.fromJson(Map<String, dynamic> json) {
    return SocialProfile(
      registered: jsonBool(json['registered']),
      name: jsonNonEmptyString(json['name']),
      verified: jsonBool(json['verified']),
      memberCode: jsonNonEmptyString(json['memberCode']),
      nameLocked: jsonBool(json['nameLocked']),
      canChangeNameAt: jsonDate(json['canChangeNameAt'])?.toLocal(),
      entryCodeRequired: jsonBool(json['entryCodeRequired']),
      rulesText: jsonString(json['rulesText']) ?? '',
      sanction: SocialSanction.tryParse(json['sanction']),
      unreadGroups: _jsonInt(json['unreadGroups']),
      answeredUnseen: _jsonInt(json['answeredUnseen']),
      liveSession: SocialLiveSession.tryParse(json['liveSession']),
      serverNow: jsonDate(json['serverNow']),
    );
  }
}

/// Una página de una lista. [nextCursor] es opaco: se manda tal cual.
class SocialPage<T> {
  const SocialPage({required this.results, this.nextCursor});

  final List<T> results;
  final String? nextCursor;

  static SocialPage<T> parse<T>(
    Map<String, dynamic> json,
    T? Function(Map<String, dynamic>) parseItem,
  ) {
    return SocialPage(
      results: jsonObjectList(
        json['results'],
      ).map(parseItem).whereType<T>().toList(),
      nextCursor: jsonNonEmptyString(json['nextCursor']),
    );
  }
}

/// Resultado de crear algo con un `clientKey`. Un reintento de algo que la
/// persona ya borró regresa [SocialReplayDeleted] (CM-30).
sealed class SocialCreateResult<T> {
  const SocialCreateResult();
}

final class SocialCreated<T> extends SocialCreateResult<T> {
  const SocialCreated(this.item);

  final T item;
}

final class SocialReplayDeleted<T> extends SocialCreateResult<T> {
  const SocialReplayDeleted();
}

class SocialPost {
  const SocialPost({
    required this.id,
    required this.author,
    required this.body,
    required this.createdAt,
    this.commentCount = 0,
    this.reactionCount = 0,
    this.reactedByMe = false,
    this.mine = false,
  });

  final String id;
  final SocialAuthor author;
  final String body;
  final DateTime createdAt;
  final int commentCount;
  final int reactionCount;
  final bool reactedByMe;
  final bool mine;

  SocialPost copyWith({
    int? commentCount,
    int? reactionCount,
    bool? reactedByMe,
  }) => SocialPost(
    id: id,
    author: author,
    body: body,
    createdAt: createdAt,
    commentCount: commentCount ?? this.commentCount,
    reactionCount: reactionCount ?? this.reactionCount,
    reactedByMe: reactedByMe ?? this.reactedByMe,
    mine: mine,
  );

  static SocialPost? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final author = SocialAuthor.tryParse(json['author']);
    final createdAt = jsonDate(json['createdAt']);
    if (id == null || author == null || createdAt == null) return null;
    return SocialPost(
      id: id,
      author: author,
      body: jsonString(json['body']) ?? '',
      createdAt: createdAt.toLocal(),
      commentCount: _jsonInt(json['commentCount']),
      reactionCount: _jsonInt(json['reactionCount']),
      reactedByMe: jsonBool(json['reactedByMe']),
      mine: jsonBool(json['mine']),
    );
  }
}

class SocialComment {
  const SocialComment({
    required this.id,
    required this.author,
    required this.body,
    required this.createdAt,
    this.mine = false,
  });

  final String id;
  final SocialAuthor author;
  final String body;
  final DateTime createdAt;
  final bool mine;

  static SocialComment? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final author = SocialAuthor.tryParse(json['author']);
    final createdAt = jsonDate(json['createdAt']);
    if (id == null || author == null || createdAt == null) return null;
    return SocialComment(
      id: id,
      author: author,
      body: jsonString(json['body']) ?? '',
      createdAt: createdAt.toLocal(),
      mine: jsonBool(json['mine']),
    );
  }
}

enum IntentionKind {
  intention('intention'),
  dedication('dedication');

  const IntentionKind(this.wire);

  final String wire;

  static IntentionKind? fromWire(Object? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }
}

class SocialIntention {
  const SocialIntention({
    required this.id,
    required this.kind,
    required this.body,
    required this.createdAt,
    this.anonymous = false,
    this.author,
    this.accompanyCount = 0,
    this.accompaniedByMe = false,
    this.mine = false,
  });

  final String id;
  final IntentionKind kind;
  final String body;
  final DateTime createdAt;
  final bool anonymous;

  /// `null` cuando es anónima: los demás miembros no saben quién la escribió.
  final SocialAuthor? author;
  final int accompanyCount;
  final bool accompaniedByMe;
  final bool mine;

  SocialIntention copyWith({int? accompanyCount, bool? accompaniedByMe}) =>
      SocialIntention(
        id: id,
        kind: kind,
        body: body,
        createdAt: createdAt,
        anonymous: anonymous,
        author: author,
        accompanyCount: accompanyCount ?? this.accompanyCount,
        accompaniedByMe: accompaniedByMe ?? this.accompaniedByMe,
        mine: mine,
      );

  static SocialIntention? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final kind = IntentionKind.fromWire(json['kind']);
    final createdAt = jsonDate(json['createdAt']);
    if (id == null || kind == null || createdAt == null) return null;
    final anonymous = jsonBool(json['anonymous']);
    return SocialIntention(
      id: id,
      kind: kind,
      body: jsonString(json['body']) ?? '',
      createdAt: createdAt.toLocal(),
      anonymous: anonymous,
      // Una anónima nunca muestra autor, aunque llegara uno.
      author: anonymous ? null : SocialAuthor.tryParse(json['author']),
      accompanyCount: _jsonInt(json['accompanyCount']),
      accompaniedByMe: jsonBool(json['accompaniedByMe']),
      mine: jsonBool(json['mine']),
    );
  }
}

/// Con quién se puede compartir una pregunta cuando el equipo la responde.
enum QuestionShareMode {
  publicAnonymous('public_anonymous'),
  publicNamed('public_named'),
  private('private');

  const QuestionShareMode(this.wire);

  final String wire;

  static QuestionShareMode? fromWire(Object? value) {
    for (final mode in values) {
      if (mode.wire == value) return mode;
    }
    return null;
  }
}

enum QuestionStatus {
  pending('pending'),
  answered('answered'),
  declined('declined');

  const QuestionStatus(this.wire);

  final String wire;

  static QuestionStatus fromWire(Object? value) {
    for (final status in values) {
      if (status.wire == value) return status;
    }
    return pending;
  }
}

enum QuestionScope {
  published('published'),
  mine('mine');

  const QuestionScope(this.wire);

  final String wire;
}

class SocialAnswer {
  const SocialAnswer({required this.body, this.answeredAt, this.author});

  final String body;
  final DateTime? answeredAt;
  final SocialAuthor? author;

  static SocialAnswer? tryParse(Object? json) {
    if (json is! Map) return null;
    final body = jsonNonEmptyString(json['body']);
    if (body == null) return null;
    return SocialAnswer(
      body: body,
      answeredAt: jsonDate(json['answeredAt'])?.toLocal(),
      author: SocialAuthor.tryParse(json['author']),
    );
  }
}

class SocialQuestion {
  const SocialQuestion({
    required this.id,
    required this.body,
    required this.askedAt,
    required this.status,
    this.author,
    this.answer,
    this.published = false,
    this.mine = false,
    this.shareMode,
    this.declineNote,
  });

  final String id;
  final String body;
  final DateTime askedAt;
  final QuestionStatus status;

  /// Solo cuando quien preguntó eligió publicarla con su nombre.
  final SocialAuthor? author;
  final SocialAnswer? answer;
  final bool published;
  final bool mine;

  /// Solo en las preguntas propias.
  final QuestionShareMode? shareMode;
  final String? declineNote;

  static SocialQuestion? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final askedAt = jsonDate(json['askedAt']);
    if (id == null || askedAt == null) return null;
    return SocialQuestion(
      id: id,
      body: jsonString(json['body']) ?? '',
      askedAt: askedAt.toLocal(),
      status: QuestionStatus.fromWire(json['status']),
      author: SocialAuthor.tryParse(json['author']),
      answer: SocialAnswer.tryParse(json['answer']),
      published: jsonBool(json['published']),
      mine: jsonBool(json['mine']),
      shareMode: QuestionShareMode.fromWire(json['shareMode']),
      declineNote: jsonNonEmptyString(json['declineNote']),
    );
  }
}

/// Alguien que bloqueé (`GET /community/blocks`).
class BlockedMember {
  const BlockedMember({required this.userId, required this.name});

  final String userId;
  final String name;

  static BlockedMember? tryParse(Map<String, dynamic> json) {
    final userId = jsonNonEmptyString(json['userId']);
    if (userId == null) return null;
    return BlockedMember(
      userId: userId,
      name: jsonNonEmptyString(json['name']) ?? '',
    );
  }
}

/// Qué se reporta (`targetType` de `POST /reports`).
enum SocialReportTarget {
  post('post'),
  comment('comment'),
  message('message'),
  intention('intention'),
  question('question'),
  member('member');

  const SocialReportTarget(this.wire);

  final String wire;
}

enum SocialReportReason {
  spam('spam'),
  abuse('abuse'),
  impersonation('impersonation'),
  sensitive('sensitive'),
  other('other');

  const SocialReportReason(this.wire);

  final String wire;
}

/// Acciones del menú de cada elemento.
enum SocialItemAction { report, block, delete }

/// Las acciones que ofrece el menú de un elemento (CM-16).
///
/// - Lo propio solo se puede eliminar.
/// - Todo lo ajeno se puede reportar.
/// - Bloquear solo cuando hay un autor con nombre que no es del equipo: una
///   intención anónima o una pregunta publicada sin nombre no se bloquean,
///   porque hacerlo revelaría quién la escribió.
Set<SocialItemAction> socialItemActions({
  required bool mine,
  required SocialAuthor? author,
}) {
  if (mine) return const {SocialItemAction.delete};
  return {
    SocialItemAction.report,
    if (author != null && !author.staff) SocialItemAction.block,
  };
}
