import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/models/community/sangha.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repositorio de comunidad en memoria que registra cada llamada.
class FakeCommunityRepository implements CommunityRepository {
  CommunityFeatures features = CommunityFeatures.none;
  Object? featuresError;
  int featuresCalls = 0;

  List<Sangha> sanghas = const [];
  List<TeachingEvent> events = const [];
  final eventCalls = <({DateTime from, DateTime to, String? sangha})>[];

  /// Páginas de comunicados por cursor (`null` = primera página).
  Map<String?, NewsPage> newsPages = {};
  final newsCalls = <({String? sangha, String? cursor})>[];

  List<TextSummary> texts = const [];
  Map<String, TextDetail> textDetails = {};

  Uri printUri = Uri.parse('https://example.org/medito/print/token');
  final printCalls = <({String id, PrintOptions options})>[];

  @override
  Future<CommunityFeatures> fetchFeatures() async {
    featuresCalls++;
    final error = featuresError;
    if (error != null) throw error;
    return features;
  }

  @override
  Future<List<Sangha>> fetchSanghas() async => sanghas;

  @override
  Future<List<TeachingEvent>> fetchEvents({
    required DateTime from,
    required DateTime to,
    String? sangha,
  }) async {
    eventCalls.add((from: from, to: to, sangha: sangha));
    // Como el servidor: eventos que se cruzan con la ventana.
    return events
        .where((e) => sangha == null || e.sangha?.id == sangha)
        .where((e) => e.startsAt.isBefore(to) && e.endsAt.isAfter(from))
        .toList();
  }

  @override
  Future<NewsPage> fetchNews({
    String? sangha,
    String? cursor,
    int limit = 20,
  }) async {
    newsCalls.add((sangha: sangha, cursor: cursor));
    return newsPages[cursor] ?? const NewsPage(results: []);
  }

  @override
  Future<List<TextSummary>> fetchTexts() async => texts;

  @override
  Future<TextDetail> fetchText(String id) async => textDetails[id]!;

  @override
  Future<Uri> createPrintLink(String id, PrintOptions options) async {
    printCalls.add((id: id, options: options));
    return printUri;
  }
}

/// App mínima en español con el repositorio falso y un lanzador de enlaces
/// que solo anota lo que se abrió.
Future<Widget> communityTestApp({
  required FakeCommunityRepository repository,
  required Widget child,
  List<Uri>? launched,
  Map<String, Object> prefs = const {},
  DateTime Function()? clock,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      communityRepositoryProvider.overrideWithValue(repository),
      sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      if (clock != null) communityClockProvider.overrideWithValue(clock),
      externalUrlLauncherProvider.overrideWithValue((uri) async {
        launched?.add(uri);
        return true;
      }),
    ],
    retry: (_, _) => null,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}
