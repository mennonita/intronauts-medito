import 'community_json.dart';

/// Secciones de comunidad que la instalación activa (`GET /features`).
///
/// Todo en falso equivale a la app de siempre: no aparece ninguna sección
/// nueva. Es el valor cuando el servidor no responde o no conoce la ruta.
class CommunityFeatures {
  const CommunityFeatures({
    this.sanghas = false,
    this.events = false,
    this.announcements = false,
    this.texts = false,
    this.donations = false,
    this.donationUrl,
  });

  static const none = CommunityFeatures();

  final bool sanghas;
  final bool events;
  final bool announcements;
  final bool texts;
  final bool donations;

  /// Página de donativos de la instalación; solo se acepta `https`.
  final String? donationUrl;

  /// «Donar» aparece solo cuando hay una página de donativos segura.
  bool get showDonate => donationUri != null;

  Uri? get donationUri {
    final raw = donationUrl;
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  bool get hasAny => events || announcements || texts || showDonate;

  factory CommunityFeatures.fromJson(Map<String, dynamic> json) {
    return CommunityFeatures(
      sanghas: jsonBool(json['sanghas']),
      events: jsonBool(json['events']),
      announcements: jsonBool(json['announcements']),
      texts: jsonBool(json['texts']),
      donations: jsonBool(json['donations']),
      donationUrl: jsonNonEmptyString(json['donationUrl']),
    );
  }

  Map<String, dynamic> toJson() => {
    'sanghas': sanghas,
    'events': events,
    'announcements': announcements,
    'texts': texts,
    'donations': donations,
    'donationUrl': donationUrl,
  };

  @override
  bool operator ==(Object other) =>
      other is CommunityFeatures &&
      other.sanghas == sanghas &&
      other.events == events &&
      other.announcements == announcements &&
      other.texts == texts &&
      other.donations == donations &&
      other.donationUrl == donationUrl;

  @override
  int get hashCode => Object.hash(
    sanghas,
    events,
    announcements,
    texts,
    donations,
    donationUrl,
  );
}
