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
    this.expiresAt,
  });

  final String id;
  final String title;

  /// Markdown.
  final String body;
  final DateTime publishedAt;

  /// `null` = comunicado general.
  final SanghaRef? sangha;

  /// Cuándo deja de mostrarse; `null` = no vence.
  final DateTime? expiresAt;

  bool isExpiredAt(DateTime now) {
    final expiry = expiresAt;
    return expiry != null && !now.isBefore(expiry);
  }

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
      expiresAt: jsonDate(json['expiresAt'])?.toLocal(),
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
