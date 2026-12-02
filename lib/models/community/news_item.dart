import 'community_json.dart';
import 'sangha.dart';

/// Un comunicado publicado.
class NewsItem {
  const NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.sangha,
  });

  final String id;
  final String title;

  /// Markdown.
  final String body;
  final DateTime publishedAt;

  /// `null` = comunicado general.
  final SanghaRef? sangha;

  static NewsItem? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    final publishedAt = jsonDate(json['publishedAt']);
    if (id == null || title == null || publishedAt == null) return null;
    return NewsItem(
      id: id,
      title: title,
      body: jsonString(json['body']) ?? '',
      publishedAt: publishedAt.toLocal(),
      sangha: SanghaRef.tryParse(json['sangha']),
    );
  }
}

/// Una página de `GET /news`. [nextCursor] es opaco: se devuelve tal cual
/// en la siguiente petición; `null` = no hay más.
class NewsPage {
  const NewsPage({required this.results, this.nextCursor});

  final List<NewsItem> results;
  final String? nextCursor;

  factory NewsPage.fromJson(Map<String, dynamic> json) {
    return NewsPage(
      results: jsonObjectList(
        json['results'],
      ).map(NewsItem.tryParse).whereType<NewsItem>().toList(),
      nextCursor: jsonNonEmptyString(json['nextCursor']),
    );
  }
}
