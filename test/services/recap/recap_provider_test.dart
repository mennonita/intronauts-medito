import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/local_audio_completed.dart';
import 'package:medito/models/pack/pack_model.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/providers/meditation/track_provider.dart';
import 'package:medito/providers/pack/pack_provider.dart';
import 'package:medito/providers/recap/recap_provider.dart';
import 'package:medito/providers/recap/recap_track_cache_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/services/practice/session_duration_store.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TrackRepository extends Mock implements TrackRepository {}

void main() {
  test(
    'existing provider results fill offline title and duration caches',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = _TrackRepository();
      const track = Track(
        id: 'guided',
        title: 'Respirar',
        coverUrl: '',
        description: '',
        isPublished: true,
        hasBackgroundSound: false,
        voices: [
          TrackVoice(
            audioFiles: [
              TrackAudioFile(id: 'long', path: 'long.mp3', duration: 720000),
              TrackAudioFile(id: 'short', path: 'short.mp3', duration: 300000),
            ],
          ),
          TrackVoice(
            audioFiles: [
              TrackAudioFile(id: 'other', path: 'other.mp3', duration: 60000),
            ],
          ),
        ],
      );
      when(
        () => repository.fetchTrack('guided'),
      ).thenAnswer((_) async => track);
      final container = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          trackRepositoryProvider.overrideWith((ref) => repository),
          packCatalogProvider.overrideWith(
            (ref) => const [
              PackModel(
                id: 'pack',
                title: 'Pack',
                items: [
                  PackItemsModel(
                    type: 'track',
                    id: 'catalog-track',
                    title: 'Estar aquí',
                    path: '',
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      container.read(recapTrackCacheProvider);
      await container.read(packCatalogProvider.future);
      await container.read(tracksProvider(trackId: 'guided').future);
      await container.pump();

      final cache = container.read(recapTrackCacheProvider);
      expect(cache.titles, {
        'guided': 'Respirar',
        'catalog-track': 'Estar aquí',
      });
      expect(cache.durations, {'guided': 300});
      expect(
        jsonDecode(prefs.getString('track_title_cache_v1')!),
        cache.titles,
      );
      expect(
        jsonDecode(prefs.getString('track_duration_cache_v1')!),
        cache.durations,
      );

      final offline = ProviderContainer.test(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      final restored = offline.read(recapTrackCacheProvider);
      expect(restored.titles, cache.titles);
      expect(restored.durations, cache.durations);
      verify(() => repository.fetchTrack('guided')).called(1);
    },
  );

  test('entries read only durations stored for the current account', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sessions = [
      for (final day in [1, 2, 3])
        LocalAudioCompleted(
          id: 'track',
          timestamp: DateTime(2025, 1, day).millisecondsSinceEpoch,
        ),
    ];
    final store = SessionDurationStore(prefs);
    for (final session in sessions) {
      final key = SessionDurationStore.sessionKey(
        session.id,
        session.timestamp,
      );
      await store.write('account-a', key, 120);
      await store.write('account-b', key, 600);
    }

    const account = (key: 'account-a', historyEpoch: 0, playbackEpoch: 0);
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        recapDateProvider.overrideWithValue(DateTime(2025, 12)),
        recapAccountReaderProvider.overrideWithValue(() => account),
        recapHistoryProvider.overrideWith(
          (ref) => (account: account, sessions: sessions),
        ),
      ],
    );
    await container.read(recapHistoryProvider.future);
    final recap = container.read(recapEntriesProvider).single.recap;
    expect(recap.minutesQuality, RecapMinutesQuality.exact);
    expect(recap.minutes, 6);
  });
}
