import 'community_json.dart';

/// Un texto u oración en la lista (`GET /texts`).
class TextSummary {
  const TextSummary({
    required this.id,
    required this.title,
    this.summary,
    this.hasPhonetics = false,
    this.hasTibetan = false,
  });

  final String id;
  final String title;
  final String? summary;
  final bool hasPhonetics;
  final bool hasTibetan;

  static TextSummary? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;
    return TextSummary(
      id: id,
      title: title,
      summary: jsonNonEmptyString(json['summary']),
      hasPhonetics: jsonBool(json['hasPhonetics']),
      hasTibetan: jsonBool(json['hasTibetan']),
    );
  }

  static List<TextSummary> listFromJson(Object? value) => jsonObjectList(
    value,
  ).map(TextSummary.tryParse).whereType<TextSummary>().toList();
}

/// Un bloque de una oración. Cada campo es opcional; los saltos de línea se
/// conservan tal cual.
class TextBlock {
  const TextBlock({
    required this.id,
    this.heading,
    this.tibetan,
    this.phonetics,
    this.translation,
    this.instructions,
  });

  final String id;
  final String? heading;
  final String? tibetan;
  final String? phonetics;
  final String? translation;
  final String? instructions;

  static TextBlock? tryParse(Map<String, dynamic> json, int index) {
    final block = TextBlock(
      id: jsonNonEmptyString(json['id']) ?? 'bloque-$index',
      heading: jsonNonEmptyString(json['heading']),
      tibetan: jsonNonEmptyString(json['tibetan']),
      phonetics: jsonNonEmptyString(json['phonetics']),
      translation: jsonNonEmptyString(json['translation']),
      instructions: jsonNonEmptyString(json['instructions']),
    );
    final empty =
        block.heading == null &&
        block.tibetan == null &&
        block.phonetics == null &&
        block.translation == null &&
        block.instructions == null;
    return empty ? null : block;
  }
}

/// Una práctica guiada relacionada con el texto.
class RelatedTrack {
  const RelatedTrack({required this.id, required this.title, this.coverUrl});

  final String id;
  final String title;
  final String? coverUrl;

  static RelatedTrack? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;
    return RelatedTrack(
      id: id,
      title: title,
      coverUrl: jsonNonEmptyString(json['coverUrl']),
    );
  }
}

/// Un texto completo (`GET /texts/:id`).
class TextDetail {
  const TextDetail({
    required this.id,
    required this.title,
    this.body = '',
    this.blocks = const [],
    this.relatedTracks = const [],
  });

  final String id;
  final String title;

  /// Introducción en texto plano.
  final String body;
  final List<TextBlock> blocks;
  final List<RelatedTrack> relatedTracks;

  bool get hasTibetan => blocks.any((b) => b.tibetan != null);
  bool get hasPhonetics => blocks.any((b) => b.phonetics != null);
  bool get hasTranslation => blocks.any((b) => b.translation != null);

  static TextDetail? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;
    final rawBlocks = jsonObjectList(json['blocks']);
    return TextDetail(
      id: id,
      title: title,
      body: jsonString(json['body']) ?? '',
      blocks: [
        for (var i = 0; i < rawBlocks.length; i++)
          ?TextBlock.tryParse(rawBlocks[i], i),
      ],
      relatedTracks: jsonObjectList(
        json['relatedTracks'],
      ).map(RelatedTrack.tryParse).whereType<RelatedTrack>().toList(),
    );
  }
}

/// Qué campos incluir en la versión para imprimir.
class PrintOptions {
  const PrintOptions({
    required this.phonetics,
    required this.tibetan,
    required this.translation,
  });

  final bool phonetics;
  final bool tibetan;
  final bool translation;

  Map<String, dynamic> toJson() => {
    'phonetics': phonetics,
    'tibetan': tibetan,
    'translation': translation,
  };

  @override
  bool operator ==(Object other) =>
      other is PrintOptions &&
      other.phonetics == phonetics &&
      other.tibetan == tibetan &&
      other.translation == translation;

  @override
  int get hashCode => Object.hash(phonetics, tibetan, translation);

  @override
  String toString() =>
      'PrintOptions(phonetics: $phonetics, tibetan: $tibetan, '
      'translation: $translation)';
}
