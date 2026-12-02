import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'practice_write_result.dart';

typedef Milestone = ({String id, ShareCardData data});

Iterable<Milestone> crossedSessionMilestones(PracticeWriteResult result) sync* {
  // Con estadísticas desactualizadas, el aviso puede faltar o aparecer
  // aunque el logro ya se haya alcanzado en otro dispositivo.
  for (final days in const [100, 30, 7]) {
    if (result.before.currentStreak < days &&
        result.after.currentStreak >= days) {
      yield (id: 'streak-$days', data: StreakMilestoneCard(days: days));
    }
  }
  for (final count in const [100, 50, 10]) {
    if (result.before.sessions < count && result.after.sessions >= count) {
      yield (id: 'sessions-$count', data: SessionsMilestoneCard(count: count));
    }
  }
}

class MilestoneStore {
  const MilestoneStore(this._prefs);

  final SharedPreferences _prefs;
  static final _deleting = <String>{};
  static final _writes = <String, Future<void>>{};

  String _key(String accountKey) =>
      '${SharedPreferenceConstants.celebratedMilestones}:$accountKey';

  Set<String> read(String accountKey) =>
      (_prefs.getStringList(_key(accountKey)) ?? const []).toSet();

  Future<void> markShown(String accountKey, String id) async {
    if (_deleting.contains(accountKey)) return;
    final key = _key(accountKey);
    final previous = _prefs.getStringList(key) ?? const <String>[];
    if (previous.contains(id)) return;
    final write = _prefs.setStringList(key, [...previous, id]).then((saved) {
      if (!saved) throw StateError('No se pudo guardar el logro');
    });
    _writes[accountKey] = write;
    try {
      await write;
    } finally {
      if (identical(_writes[accountKey], write)) _writes.remove(accountKey);
    }
  }

  Future<void> deleteAccount(String accountKey) async {
    _deleting.add(accountKey);
    try {
      await _writes[accountKey]?.catchError((Object _) {});
      final key = _key(accountKey);
      if (!await _prefs.remove(key)) {
        throw StateError('No se pudo borrar el registro de logros');
      }
    } finally {
      _deleting.remove(accountKey);
    }
  }
}
