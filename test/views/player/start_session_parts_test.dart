import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/repositories/downloader/downloader_repository.dart';
import 'package:medito/views/player/player_view.dart';
import 'package:medito/views/player/start_session.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/track/track_view.dart';

import '../track/configurator/configurator_test_support.dart';

class _Downloads extends Fake implements DownloaderRepository {
  _Downloads(this.downloaded);

  final bool downloaded;
  final checked = <String>[];

  @override
  Future<String?> getDownloadedFile(String fileName) async {
    checked.add(fileName);
    return downloaded ? '/downloads/$fileName' : null;
  }
}

void main() {
  setUpAll(setupConfiguratorTest);

  for (final (track, downloaded) in [
    (practice, false),
    (practice, true),
    (regularTrack, false),
  ]) {
    testWidgets(
      'abre la práctica adecuada: ${track.id}, descarga: $downloaded',
      (tester) async {
        final repository = ConfiguratorTestRepository({track.id: track});
        final player = ConfiguratorTestPlayer();
        final observer = ConfiguratorTestObserver();
        final downloads = _Downloads(downloaded);
        await tester.pumpWidget(
          configuratorTestApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) => TextButton(
                  child: const Text('Abrir práctica'),
                  onPressed: () => startSession(
                    context,
                    ref,
                    trackId: track.id,
                    path: '/tracks/${track.id}',
                  ),
                ),
              ),
            ),
            repository: repository,
            player: player,
            prefs: MemoryPrefs({
              SharedPreferenceConstants.lastSelectedGuideName: 'Guía',
              'meditation_duration_preference': 60000,
            }),
            observers: [observer],
            overrides: [
              downloaderRepositoryProvider.overrideWithValue(downloads),
            ],
          ),
        );
        final button = find.text('Abrir práctica');
        await tester.tap(button);
        await tester.idle();

        final route = observer.pushed.last as MaterialPageRoute;
        final page = route.builder(tester.element(button));
        if (track.hasParts && !downloaded) {
          expect(page, isA<TrackView>());
          expect((page as TrackView).trackId, track.id);
          expect(player.prepared, isEmpty);
        } else {
          expect(page, isA<PlayerView>());
          expect(
            player.prepared.single.fileId,
            track.voices.single.audioFiles.single.id,
          );
        }
        expect(
          downloads.checked,
          track.hasParts ? ['practice-original.mp3'] : isEmpty,
        );
        expect(repository.requests, isEmpty);
        expect(observer.pushed, hasLength(2));
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
