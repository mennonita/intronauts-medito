import '../../community/community_json.dart';

/// Momento de una sesión de «Meditar juntos» según la hora del servidor.
enum SocialSessionPhase { upcoming, lobby, live, ended }

/// La sala abre 15 minutos antes del inicio.
const kSocialSessionLobby = Duration(minutes: 15);

SocialSessionPhase _phase(Object? value) => switch (jsonString(value)) {
  'lobby' => SocialSessionPhase.lobby,
  'live' => SocialSessionPhase.live,
  'ended' => SocialSessionPhase.ended,
  _ => SocialSessionPhase.upcoming,
};

int? _count(Object? value) => value is int && value >= 0 ? value : null;

/// Una sesión de «Meditar juntos». Las horas son instantes (UTC); la
/// pantalla las muestra en la hora local del teléfono.
class SocialSession {
  const SocialSession({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.phase,
    this.description,
    this.cancelled = false,
    this.count,
    this.participantsCount,
  });

  final String id;
  final String title;
  final String? description;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool cancelled;

  /// Fase que dijo el servidor en su última respuesta.
  final SocialSessionPhase phase;

  /// Personas en la sala o meditando; `null` cuando no aplica.
  final int? count;

  /// Total de personas que meditaron; solo cuando la sesión ya terminó.
  final int? participantsCount;

  int get startMs => startsAt.millisecondsSinceEpoch;
  int get endMs => endsAt.millisecondsSinceEpoch;
  Duration get duration => endsAt.difference(startsAt);

  /// Fase según la hora del servidor [nowMs]; sin hora, la última conocida.
  SocialSessionPhase phaseAt(int? nowMs) {
    if (nowMs == null) return phase;
    if (nowMs >= endMs) return SocialSessionPhase.ended;
    if (nowMs >= startMs) return SocialSessionPhase.live;
    if (nowMs >= startMs - kSocialSessionLobby.inMilliseconds) {
      return SocialSessionPhase.lobby;
    }
    return SocialSessionPhase.upcoming;
  }

  SocialSession copyWith({
    DateTime? startsAt,
    DateTime? endsAt,
    bool? cancelled,
    SocialSessionPhase? phase,
    int? count,
    int? participantsCount,
  }) => SocialSession(
    id: id,
    title: title,
    description: description,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    cancelled: cancelled ?? this.cancelled,
    phase: phase ?? this.phase,
    count: count ?? this.count,
    participantsCount: participantsCount ?? this.participantsCount,
  );

  static SocialSession? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = jsonNonEmptyString(json['id']);
    final startsAt = jsonDate(json['startsAt']);
    final endsAt = jsonDate(json['endsAt']);
    if (id == null || startsAt == null || endsAt == null) return null;
    if (!endsAt.isAfter(startsAt)) return null;
    return SocialSession(
      id: id,
      title: jsonString(json['title']) ?? '',
      description: jsonNonEmptyString(json['description']),
      startsAt: startsAt.toUtc(),
      endsAt: endsAt.toUtc(),
      cancelled: json['status'] == 'cancelled',
      phase: _phase(json['phase']),
      count: _count(json['count']),
      participantsCount: _count(json['participantsCount']),
    );
  }
}

/// Respuesta de un latido de presencia: la ventana vigente de la sesión.
class SocialPresence {
  const SocialPresence({
    required this.startsAt,
    required this.endsAt,
    required this.cancelled,
    required this.phase,
    required this.count,
  });

  final DateTime startsAt;
  final DateTime endsAt;
  final bool cancelled;
  final SocialSessionPhase phase;
  final int count;

  int get startMs => startsAt.millisecondsSinceEpoch;
  int get endMs => endsAt.millisecondsSinceEpoch;

  static SocialPresence? tryParse(Map<String, dynamic> json) {
    final startsAt = jsonDate(json['startsAt']);
    final endsAt = jsonDate(json['endsAt']);
    if (startsAt == null || endsAt == null || !endsAt.isAfter(startsAt)) {
      return null;
    }
    return SocialPresence(
      startsAt: startsAt.toUtc(),
      endsAt: endsAt.toUtc(),
      cancelled: json['status'] == 'cancelled',
      phase: _phase(json['phase']),
      count: _count(json['count']) ?? 0,
    );
  }
}
