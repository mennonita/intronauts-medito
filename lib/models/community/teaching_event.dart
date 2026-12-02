import 'community_json.dart';
import 'sangha.dart';

/// Un evento del calendario de enseñanzas.
class TeachingEvent {
  const TeachingEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    this.description,
    this.timezone,
    this.location,
    this.onlineUrl,
    this.sangha,
    this.cancelled = false,
  });

  final String id;
  final String title;
  final String? description;

  /// Instantes en la hora del dispositivo.
  final DateTime startsAt;
  final DateTime endsAt;

  /// Zona horaria con la que se publicó (informativa).
  final String? timezone;
  final String? location;
  final String? onlineUrl;

  /// `null` = evento general, para todas las sanghas.
  final SanghaRef? sangha;
  final bool cancelled;

  /// Enlace para unirse en línea; solo `https`.
  Uri? get onlineUri {
    final raw = onlineUrl;
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  /// Verdadero si el evento ocupa alguna parte del día local [day].
  bool occursOn(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    return startsAt.isBefore(dayEnd) && endsAt.isAfter(dayStart);
  }

  static TeachingEvent? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    final startsAt = jsonDate(json['startsAt']);
    final endsAt = jsonDate(json['endsAt']);
    if (id == null || title == null || startsAt == null || endsAt == null) {
      return null;
    }
    return TeachingEvent(
      id: id,
      title: title,
      description: jsonNonEmptyString(json['description']),
      startsAt: startsAt.toLocal(),
      endsAt: endsAt.toLocal(),
      timezone: jsonNonEmptyString(json['timezone']),
      location: jsonNonEmptyString(json['location']),
      onlineUrl: jsonNonEmptyString(json['onlineUrl']),
      sangha: SanghaRef.tryParse(json['sangha']),
      cancelled: json['status'] == 'cancelled',
    );
  }

  static List<TeachingEvent> listFromJson(Object? value) {
    final events = jsonObjectList(
      value,
    ).map(TeachingEvent.tryParse).whereType<TeachingEvent>().toList();
    events.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return events;
  }
}
