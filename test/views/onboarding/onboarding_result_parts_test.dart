import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/types/type_constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/models/pack/pack_model.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/views/onboarding/onboarding_result_screen.dart';
import 'package:medito/views/track/track_view.dart';

import '../track/configurator/configurator_test_support.dart';

class _Stats extends StatsNotifier {
  @override
  Future<LocalAllStats> build() async => LocalAllStats.empty();
}

PackModel _pack(List<Track> tracks) => PackModel(
  id: 'first-pack',
  title: 'Primeros pasos',
  items: [
    for (final track in tracks)
      PackItemsModel(
        type: TypeConstants.track,
        id: track.id,
        title: track.title,
        path: '/tracks/${track.id}',
      ),
  ],
);

void main() {
  setUpAll(setupConfiguratorTest);

  for (final hasRegularTrack in [true, false]) {
    testWidgets(
      'elige el audio inicial o abre el configurador: $hasRegularTrack',
      (tester) async {
        final moreParts = practice.copyWith(id: 'another');
        final tracks = [practice, moreParts, if (hasRegularTrack) regularTrack];
        final repository = ConfiguratorTestRepository({
          for (final track in tracks) track.id: track,
        });
        final player = ConfiguratorTestPlayer();
        final observer = ConfiguratorTestObserver();
        await tester.pumpWidget(
          configuratorTestApp(
            home: Scaffold(
              body: OnboardingResultScreen(
                state: OnboardingResultState.stateA,
                showMeditation: true,
                onGetStarted: () {},
              ),
            ),
            repository: repository,
            player: player,
            observers: [observer],
            overrides: [
              onboardingPackProvider.overrideWith((ref) async => _pack(tracks)),
              statsProvider.overrideWith(_Stats.new),
              audioStateProvider.overrideWith(AudioStateNotifier.new),
            ],
          ),
        );
        for (var i = 0; i < tracks.length + 2; i++) {
          await tester.pump();
        }
        final resultContext = tester.element(
          find.byType(OnboardingResultScreen),
        );
        final l10n = AppLocalizations.of(resultContext)!;
        final begin = find.text(
          hasRegularTrack
              ? l10n.onboardingFirstMeditationBegin
              : l10n.trackConfiguratorTitle,
        );
        await tester.ensureVisible(begin);
        await tester.tap(begin);
        await tester.idle();

        expect(repository.fetched, tracks.map((track) => track.id));
        expect(repository.requests, isEmpty);
        if (hasRegularTrack) {
          expect(player.played.single.trackId, regularTrack.id);
          expect(observer.pushed, hasLength(1));
        } else {
          expect(player.played, isEmpty);
          expect(observer.pushed, hasLength(2));
          final page = (observer.pushed.last as MaterialPageRoute<void>)
              .builder(resultContext);
          expect(page, isA<TrackView>());
          expect((page as TrackView).trackId, practice.id);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
