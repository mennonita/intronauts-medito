import 'package:medito/services/account/playback_account.dart';
import 'package:medito/utils/stats_manager.dart';

class ShareAccount {
  ShareAccount({String? accountKey})
    : _stats = StatsManager(),
      key = accountKey ?? StatsManager().shareAccountKey,
      _statsGeneration = StatsManager().localGeneration,
      _playbackGeneration = PlaybackAccount.generation;

  final StatsManager _stats;
  final String key;
  final int _statsGeneration;
  final int _playbackGeneration;

  Stream<void> get changes => _stats.shareAccountChanges;

  bool get isCurrent =>
      _stats.isShareAccountStable &&
      key == _stats.shareAccountKey &&
      _statsGeneration == _stats.localGeneration &&
      PlaybackAccount.isCurrent(_playbackGeneration);
}
