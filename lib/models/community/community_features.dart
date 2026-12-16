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
    this.feed = false,
    this.groups = false,
    this.sessions = false,
    this.questions = false,
    this.intentions = false,
    this.bardo = false,
    this.journeys = false,
    this.journal = false,
    this.signals = false,
    this.subscriptions = false,
    this.dreamYoga = false,
  });

  static const none = CommunityFeatures();

  final bool sanghas;
  final bool events;
  final bool announcements;
  final bool texts;
  final bool donations;

  /// Página de donativos de la instalación; solo se acepta `https`.
  final String? donationUrl;

  // Comunidad social: muro, grupos con chat, «Meditar juntos», preguntas,
  // intenciones y dedicaciones, y plegarias del Bardo.
  final bool feed;
  final bool groups;
  final bool sessions;
  final bool questions;
  final bool intentions;
  final bool bardo;
  final bool journeys;
  final bool journal;
  final bool signals;
  final bool subscriptions;
  final bool dreamYoga;

  /// La entrada «Comunidad» aparece si al menos una sección social está activa.
  bool get hasSocial =>
      feed || groups || sessions || questions || intentions || bardo;

  /// «Donar» aparece solo cuando hay una página de donativos segura.
  bool get showDonate => donationUri != null;

  Uri? get donationUri {
    final raw = donationUrl;
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  bool get hasAny =>
      events || announcements || texts || showDonate || hasSocial;

  factory CommunityFeatures.fromJson(Map<String, dynamic> json) {
    return CommunityFeatures(
      sanghas: jsonBool(json['sanghas']),
      events: jsonBool(json['events']),
      announcements: jsonBool(json['announcements']),
      texts: jsonBool(json['texts']),
      donations: jsonBool(json['donations']),
      donationUrl: jsonNonEmptyString(json['donationUrl']),
      feed: jsonBool(json['feed']),
      groups: jsonBool(json['groups']),
      sessions: jsonBool(json['sessions']),
      questions: jsonBool(json['questions']),
      intentions: jsonBool(json['intentions']),
      bardo: jsonBool(json['bardo']),
      journeys: jsonBool(json['journeys']),
      journal: jsonBool(json['journal']),
      signals: jsonBool(json['signals']),
      subscriptions: jsonBool(json['subscriptions']),
      dreamYoga: jsonBool(json['dreamYoga']),
    );
  }

  Map<String, dynamic> toJson() => {
    'sanghas': sanghas,
    'events': events,
    'announcements': announcements,
    'texts': texts,
    'donations': donations,
    'donationUrl': donationUrl,
    'feed': feed,
    'groups': groups,
    'sessions': sessions,
    'questions': questions,
    'intentions': intentions,
    'bardo': bardo,
    'journeys': journeys,
    'journal': journal,
    'signals': signals,
    'subscriptions': subscriptions,
    'dreamYoga': dreamYoga,
  };

  @override
  bool operator ==(Object other) =>
      other is CommunityFeatures &&
      other.sanghas == sanghas &&
      other.events == events &&
      other.announcements == announcements &&
      other.texts == texts &&
      other.donations == donations &&
      other.donationUrl == donationUrl &&
      other.feed == feed &&
      other.groups == groups &&
      other.sessions == sessions &&
      other.questions == questions &&
      other.intentions == intentions &&
      other.bardo == bardo &&
      other.journeys == journeys &&
      other.journal == journal &&
      other.signals == signals &&
      other.subscriptions == subscriptions &&
      other.dreamYoga == dreamYoga;

  @override
  int get hashCode => Object.hash(
    sanghas,
    events,
    announcements,
    texts,
    donations,
    donationUrl,
    feed,
    groups,
    sessions,
    questions,
    intentions,
    bardo,
    journeys,
    journal,
    signals,
    subscriptions,
    dreamYoga,
  );
}
