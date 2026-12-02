import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/constants/types/type_constants.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/models/local_audio_completed.dart';
import 'package:medito/providers/milestones/practice_write_results_provider.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/milestones/practice_write_result.dart';
import 'package:medito/services/milestones/practice_write_results.dart';
import 'package:medito/services/practice/session_duration_store.dart';
import 'package:medito/services/share/share_account.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manager = StatsManager();
  late SharedPreferences prefs;
  final now = DateTime(2026, 12, 1, 0, 2);
  final timestamp = now.millisecondsSinceEpoch;

  setUp(() async {
    manager.resetForTesting();
    SharedPreferences.setMockInitialValues({
      SharedPreferenceConstants.localAllStatsKey: jsonEncode(
        LocalAllStats.empty()
            .copyWith(totalTracksCompleted: 9, tracksChecked: ['first'])
            .toJson(),
      ),
    });
    prefs = await SharedPreferences.getInstance();
    await manager.initializeForTesting(requireVerifiedUser: true);
    manager.setCurrentDateForTesting(now);
  });
  tearDown(manager.resetForTesting);

  test(
    'publica la sesión guiada bajo su id y conserva su fecha almacenada',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final bus = PracticeWriteResults.instance;
      final packView = Object();
      final playbackId = Object();
      bus.openJourneyTrack('last', (
        packId: 'pack',
        owner: packView,
        isOpen: () => true,
        isCovered: () => true,
        readCatalog: () => {
          'pack': ['first', 'last'],
        },
      ));
      bus.watchGuided(
        id: playbackId,
        trackId: 'last',
        startedAt: timestamp - 500000,
        durationMs: 420000,
        accountGeneration: manager.localGeneration,
      );
      final results = <PracticeWriteResult?>[];
      final subscription = container.listen(
        practiceWriteResultsProvider.select((value) => value[playbackId]),
        (_, next) => results.add(next),
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      expect(results, [null]);

      final result = await manager.addAudioCompleted(
        LocalAudioCompleted(id: 'last', timestamp: timestamp),
        420000,
        skipPost: true,
      );
      expect(results, [null, result]);
      expect(container.read(practiceWriteResultsProvider)[Object()], isNull);
      expect(result!.before.sessions, 9);
      expect(result.after.sessions, 10);
      expect(result.accountKey, 'anon');
      expect(result.journeyId, 'pack');
      expect(result.journeyOrigin, same(packView));
      final history = await manager.localAllStats;
      final stored = history.audioCompleted!.single;
      expect(stored.timestamp, timestamp - 420000);
      final duration = SessionDurationStore(prefs);
      expect(duration.readAll('anon'), {
        SessionDurationStore.sessionKey(stored.id, stored.timestamp): 420,
      });

      await duration.write('other', 'track', 15);
      final milestones = MilestoneStore(prefs);
      await milestones.markShown('anon', 'sessions-10');
      await milestones.markShown('other', 'sessions-10');
      final account = ShareAccount();
      await manager.clearAllStats(preservePending: false);
      expect(account.isCurrent, isFalse);
      expect(container.read(practiceWriteResultsProvider), isEmpty);
      expect(duration.readAll('anon'), isEmpty);
      expect(duration.readAll('other'), {'track': 15});
      expect(milestones.read('anon'), isEmpty);
      expect(milestones.read('other'), {'sessions-10'});
    },
  );

  test(
    'un fin anterior al inicio actual nunca cruza para esta pantalla',
    () async {
      final bus = PracticeWriteResults.instance;
      final playbackId = Object();
      bus.watchGuided(
        id: playbackId,
        trackId: 'same-track',
        startedAt: timestamp + 1,
        durationMs: 60000,
        accountGeneration: manager.localGeneration,
      );
      await manager.addAudioCompleted(
        LocalAudioCompleted(id: 'same-track', timestamp: timestamp),
        60000,
        skipPost: true,
      );
      expect(bus.value, isEmpty);
    },
  );

  test(
    'el temporizador solo entrega un resultado para el guardado nuevo',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final payload = <String, dynamic>{
        TypeConstants.runIdKey: 'run-new',
        TypeConstants.trackIdKey: 'timer-120',
        TypeConstants.durationIdKey: 120000,
        TypeConstants.timestampIdKey: timestamp,
      };
      final first = await manager.recordTimerRunWithResult(payload);
      expect(first.status, TimerRecordResult.accepted);
      expect(first.practiceWrite!.after.sessions, 10);
      expect(
        container.read(practiceWriteResultsProvider)['run-new'],
        same(first.practiceWrite),
      );

      final retry = await manager.recordTimerRunWithResult(payload);
      expect(retry.status, TimerRecordResult.duplicate);
      expect(retry.practiceWrite, isNull);
      final rejected = await manager.recordTimerRunWithResult({
        ...payload,
        TypeConstants.runIdKey: 'other-run',
        timerOwnerIdKey: 'other',
      });
      expect(rejected.status, TimerRecordResult.rejected);
      expect(rejected.practiceWrite, isNull);
      expect(container.read(practiceWriteResultsProvider).keys, ['run-new']);
    },
  );

  test(
    'la marca local cruza una sola vez con el catálogo de esa escritura',
    () async {
      final heard = <PracticeWriteResult>[];
      const origin = 'open-pack';
      final catalog = {
        'pack': ['first', 'last'],
      };
      for (var i = 0; i < 2; i++) {
        await manager.setTracksChecked(
          ['last'],
          checked: true,
          journey: (
            packId: 'pack',
            owner: origin,
            isOpen: () => true,
            isCovered: () => false,
            readCatalog: () => catalog,
          ),
          onJourneyCompleted: heard.add,
        );
      }
      expect(heard.single.journeyId, 'pack');
      expect(heard.single.journeyOrigin, origin);
    },
  );
}
