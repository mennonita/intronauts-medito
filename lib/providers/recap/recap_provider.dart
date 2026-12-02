import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/local_audio_completed.dart';
import 'package:medito/providers/day_boundary_offset_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/services/account/playback_account.dart';
import 'package:medito/services/practice/session_duration_store.dart';
import 'package:medito/services/recap/recap_calculator.dart';

import 'recap_track_cache_provider.dart';

typedef RecapAccount = ({String key, int historyEpoch, int playbackEpoch});
typedef RecapEntry = ({RecapAccount account, YearlyRecap recap});
typedef RecapHistory = ({
  RecapAccount account,
  List<LocalAudioCompleted> sessions,
});

final recapDateProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  ref.onDispose(lifecycle.dispose);
  return now;
});

final recapAccountReaderProvider = Provider<RecapAccount? Function()>((ref) {
  final manager = ref.watch(statsManagerProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return () {
    final owner = manager.verifiedUserId;
    final playbackEpoch = PlaybackAccount.generation;
    if (!PlaybackAccount.isCurrent(playbackEpoch) ||
        owner != prefs.getString(SharedPreferenceConstants.serverUserId) ||
        (owner != null &&
            prefs.getBool(SharedPreferenceConstants.isLoggedIn) != true)) {
      return null;
    }
    return (
      key: manager.shareAccountKey,
      historyEpoch: manager.localGeneration,
      playbackEpoch: playbackEpoch,
    );
  };
});

final recapHistoryProvider = FutureProvider.autoDispose<RecapHistory?>((
  ref,
) async {
  final manager = ref.watch(statsManagerProvider);
  final readAccount = ref.watch(recapAccountReaderProvider);
  ref.watch(statsProvider);
  final changes = manager.shareAccountChanges.listen(
    (_) => ref.invalidateSelf(),
  );
  ref.onDispose(() => unawaited(changes.cancel()));
  await manager.initialize();
  if (!ref.mounted) return null;
  final account = readAccount();
  if (account == null) return null;
  // Obtiene el historial del dueño actual aunque Stats siga mostrando una
  // copia anterior mientras termina de actualizarse.
  final stats = await manager.localAllStats;
  if (readAccount() != account) return null;
  return (account: account, sessions: stats.audioCompleted ?? const []);
});

final recapEntriesProvider = Provider.autoDispose<List<RecapEntry>>((ref) {
  final date = ref.watch(recapDateProvider);
  final cache = ref.watch(recapTrackCacheProvider);
  final readAccount = ref.watch(recapAccountReaderProvider);
  final history = ref.watch(recapHistoryProvider).value;
  if (history == null || history.account != readAccount()) return const [];

  final durations = SessionDurationStore(
    ref.watch(sharedPreferencesProvider),
  ).readAll(history.account.key);
  final offset = ref.watch(dayBoundaryOffsetProvider).value ?? 0;
  final entries = <RecapEntry>[];
  for (final year in releasedRecapYears(date)) {
    final recap = calculateYearlyRecap(
      year: year,
      history: history.sessions,
      dayCutoff: Duration(hours: offset),
      sessionDurations: durations,
      trackDurations: cache.durations,
      trackTitles: cache.titles,
    );
    if (recap != null) entries.add((account: history.account, recap: recap));
  }
  return entries;
});

final recapHiddenProvider = NotifierProvider<RecapHidden, Set<String>>(
  RecapHidden.new,
);

String recapHiddenKey(String accountKey, int year) =>
    'recap_hidden_${accountKey}_$year';

class RecapHidden extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hide(String key) {
    state = {...state, key};
    ref.read(sharedPreferencesProvider).setBool(key, true).ignore();
  }
}
