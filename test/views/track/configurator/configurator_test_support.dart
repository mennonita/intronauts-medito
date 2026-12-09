import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/tags/tag_model.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/background_sounds/background_sounds_notifier.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/tags/tags_provider.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/views/previews/preview_support.dart';

import '../../../helpers/firebase_analytics_test_helper.dart';
import '../../../helpers/firebase_test_helper.dart';

const practice = Track(
  id: 'practice',
  title: 'Práctica guiada',
  description: 'Descripción de la práctica',
  coverUrl: 'https://images.medito.space/cover.jpg',
  isPublished: true,
  hasBackgroundSound: false,
  artist: TrackArtist(name: 'Guía', path: ''),
  voices: [
    TrackVoice(
      guideName: 'Guía',
      audioFiles: [
        TrackAudioFile(
          id: 'original',
          path: 'https://example.test/first.mp3',
          duration: 60000,
        ),
      ],
    ),
  ],
  partsRevision: 'first-revision',
  parts: [
    TrackPart(
      id: 'first',
      title: 'Respira',
      durationMs: 60000,
      defaultPauseAfterMs: 5000,
    ),
    TrackPart(
      id: 'second',
      title: 'Escucha',
      durationMs: 40000,
      defaultPauseAfterMs: 15000,
    ),
    TrackPart(
      id: 'last',
      title: 'Vuelve',
      durationMs: 25000,
      defaultPauseAfterMs: 0,
    ),
  ],
);

const regularTrack = Track(
  id: 'regular',
  title: 'Práctica inicial',
  description: '',
  coverUrl: 'https://images.medito.space/cover.jpg',
  isPublished: true,
  hasBackgroundSound: false,
  voices: [
    TrackVoice(
      guideName: 'Guía',
      audioFiles: [
        TrackAudioFile(
          id: 'standard',
          path: 'https://example.test/standard.mp3',
          duration: 60000,
        ),
      ],
    ),
  ],
);

const rain = BackgroundSoundsModel(
  id: 'rain',
  title: 'Lluvia',
  path: 'https://example.test/rain.mp3',
  duration: 60000,
);

const renderedPractice = (
  url: 'https://example.test/session.mp3?exp=123&sig=abc',
  durationMs: 139712,
  fileId: 'render-key',
);

class ConfiguratorTestRepository extends Fake implements TrackRepository {
  ConfiguratorTestRepository(
    this.tracks, {
    Map<String, List<TrackPreset>>? initialPresets,
  }) : presetsByTrack = {
         if (initialPresets != null)
           for (final entry in initialPresets.entries)
             entry.key: List<TrackPreset>.of(entry.value),
       };

  final Map<String, Track> tracks;
  final Map<String, List<TrackPreset>> presetsByTrack;
  Future<RenderedTrack> Function()? render;
  final fetched = <String>[];
  final requests = <(String, String, List<String>, List<int>)>[];
  final selectedPartsRequests = <List<Map<String, String?>>?>[];
  final savedPresets = <TrackPreset>[];
  final deletedPresetIds = <String>[];
  int _presetSeq = 0;

  @override
  Future<Track> fetchTrack(String trackId) async {
    fetched.add(trackId);
    return tracks[trackId]!;
  }

  @override
  Future<RenderedTrack> renderTrack(
    String trackId,
    String partsRevision,
    List<String> partIds,
    List<int> pausesMs, {
    List<Map<String, String?>>? selectedParts,
  }) async {
    requests.add((trackId, partsRevision, partIds, pausesMs));
    selectedPartsRequests.add(selectedParts);
    return render == null ? renderedPractice : render!();
  }

  @override
  Future<List<TrackPreset>> listTrackPresets(String trackId) async {
    return List<TrackPreset>.of(
      presetsByTrack[trackId] ?? const <TrackPreset>[],
    );
  }

  @override
  Future<TrackPreset> saveTrackPreset(
    String trackId,
    TrackPreset preset,
  ) async {
    final saved = preset.id.isNotEmpty
        ? preset
        : preset.copyWith(id: 'preset-${++_presetSeq}');
    final existing = presetsByTrack.putIfAbsent(trackId, () => <TrackPreset>[]);
    final next = <TrackPreset>[
      for (final item in existing)
        if (item.id != saved.id)
          saved.isLastUsed && item.isLastUsed
              ? item.copyWith(isLastUsed: false)
              : item,
      saved,
    ];
    presetsByTrack[trackId] = next;
    savedPresets.add(saved);
    return saved;
  }

  @override
  Future<void> deleteTrackPreset(String trackId, String presetId) async {
    deletedPresetIds.add(presetId);
    final existing = presetsByTrack[trackId];
    if (existing != null) {
      presetsByTrack[trackId] = [
        for (final item in existing)
          if (item.id != presetId) item,
      ];
    }
  }
}

class ConfiguratorTestPlayer extends PlayerProvider {
  final prepared = <PlaybackRequest>[];
  final played = <PlaybackRequest>[];

  @override
  PlaybackRequest? build() => null;

  @override
  void prepare(PlaybackRequest request) => prepared.add(request);

  @override
  Future<void> play(PlaybackRequest request) async => played.add(request);
}

class _EmptyFavorites extends FavoritesNotifier {
  @override
  Future<List<FavoriteItem>> build() async => [];
}

class ConfiguratorTestObserver extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

Future<void> setupConfiguratorTest() async {
  await FirebaseTestHelper.initializeFirebaseForTest();
  FirebaseAnalyticsTestHelper.setupFirebaseAnalyticsMocks();
}

Widget configuratorTestApp({
  required Widget home,
  required ConfiguratorTestRepository repository,
  required ConfiguratorTestPlayer player,
  MemoryPrefs? prefs,
  GlobalKey<NavigatorState>? navigatorKey,
  List<NavigatorObserver> observers = const [],
  Override? meOverride,
  List<Override> overrides = const [],
}) => ProviderScope(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs ?? MemoryPrefs({})),
    trackRepositoryProvider.overrideWithValue(repository),
    playerProvider.overrideWith(() => player),
    favoritesNotifierProvider.overrideWith(_EmptyFavorites.new),
    tagCatalogProvider.overrideWithValue(TagCatalog.empty),
    meOverride ??
        meProvider.overrideWith((ref) async => const MeModel(id: 'signed-in')),
    backgroundSoundCatalogProvider.overrideWithValue(
      const BackgroundSoundCatalog(
        sounds: [rain],
        downloadedIds: {},
        offline: false,
        loading: false,
      ),
    ),
    ...overrides,
  ],
  child: MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    navigatorKey: navigatorKey,
    navigatorObservers: observers,
    home: home,
  ),
);
