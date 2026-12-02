import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/models/community/sangha.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Valor del parámetro `sangha=` para pedir solo lo general.
const kGeneralSanghaFilter = 'general';

/// Acceso a las rutas de comunidad del servidor (`/medito/v1`).
abstract class CommunityRepository {
  Future<CommunityFeatures> fetchFeatures();

  Future<List<Sangha>> fetchSanghas();

  /// Eventos que se cruzan con la ventana [from, to). [sangha] `null` = todas.
  Future<List<TeachingEvent>> fetchEvents({
    required DateTime from,
    required DateTime to,
    String? sangha,
  });

  /// Una página de comunicados. [cursor] se manda tal cual lo dio el servidor.
  Future<NewsPage> fetchNews({String? sangha, String? cursor, int limit = 20});

  Future<List<TextSummary>> fetchTexts();

  Future<TextDetail> fetchText(String id);

  /// Enlace firmado y temporal a la versión para imprimir.
  Future<Uri> createPrintLink(String id, PrintOptions options);
}

/// Si una compilación acepta enlaces de impresión `http`: solo las de
/// depuración o del sabor `dev`. Cualquier compilación de lanzamiento de otro
/// sabor exige `https`, aunque su servidor sea `http`.
bool insecureLinksAllowedFor({required bool debug, required String? flavor}) =>
    debug || flavor == 'dev';

bool get allowInsecureCommunityLinks =>
    insecureLinksAllowedFor(debug: kDebugMode, flavor: appFlavor);

class CommunityRepositoryImpl implements CommunityRepository {
  CommunityRepositoryImpl({required this.client, bool? allowHttpLinks})
    : allowHttpLinks = allowHttpLinks ?? allowInsecureCommunityLinks;

  final HttpApiService client;

  /// Si se acepta un enlace de impresión `http` (solo fuera de producción).
  final bool allowHttpLinks;

  @override
  Future<CommunityFeatures> fetchFeatures() async {
    final response = await client.getRequest(HTTPConstants.communityFeatures);
    return CommunityFeatures.fromJson(response);
  }

  @override
  Future<List<Sangha>> fetchSanghas() async {
    final response = await client.getRequest(HTTPConstants.communitySanghas);
    return Sangha.listFromJson(response['results']);
  }

  @override
  Future<List<TeachingEvent>> fetchEvents({
    required DateTime from,
    required DateTime to,
    String? sangha,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.communityEvents,
      queryParams: {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
        'sangha': ?sangha,
      },
    );
    return TeachingEvent.listFromJson(response['results']);
  }

  @override
  Future<NewsPage> fetchNews({
    String? sangha,
    String? cursor,
    int limit = 20,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.communityNews,
      queryParams: {'limit': '$limit', 'sangha': ?sangha, 'cursor': ?cursor},
    );
    return NewsPage.fromJson(response);
  }

  @override
  Future<List<TextSummary>> fetchTexts() async {
    final response = await client.getRequest(
      HTTPConstants.communityTexts,
      queryParams: {'limit': '100'},
    );
    return TextSummary.listFromJson(response['results']);
  }

  @override
  Future<TextDetail> fetchText(String id) async {
    final response = await client.getRequest(
      '${HTTPConstants.communityTexts}/${Uri.encodeComponent(id)}',
    );
    final detail = TextDetail.tryParse(response);
    if (detail == null) throw const NotFoundError();
    return detail;
  }

  @override
  Future<Uri> createPrintLink(String id, PrintOptions options) async {
    final response = await client.postRequest(
      '${HTTPConstants.communityTexts}/${Uri.encodeComponent(id)}/'
      '${HTTPConstants.communityPrintLink}',
      body: options.toJson(),
    );
    final url = response['url'];
    final uri = url is String ? Uri.tryParse(url) : null;
    final secure = uri?.scheme == 'https';
    final allowedHttp = allowHttpLinks && uri?.scheme == 'http';
    if (uri == null || uri.host.isEmpty || !(secure || allowedHttp)) {
      throw const UnknownError();
    }
    return uri;
  }
}

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepositoryImpl(client: HttpApiService());
});
