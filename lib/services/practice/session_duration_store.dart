import 'dart:convert';

import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionDurationStore {
  const SessionDurationStore(this._prefs);

  final SharedPreferences _prefs;

  static String sessionKey(String trackId, int timestamp) =>
      '$trackId@$timestamp';

  String _key(String accountKey) =>
      '${SharedPreferenceConstants.sessionDurations}:$accountKey';

  Map<String, int> readAll(String accountKey) {
    final raw = _prefs.getString(_key(accountKey));
    if (raw == null) return {};
    try {
      final entries = jsonDecode(raw);
      if (entries is! Map<String, dynamic>) return {};
      return {
        for (final entry in entries.entries)
          if (entry.value is int && (entry.value as int) >= 0)
            entry.key: entry.value as int,
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> write(String accountKey, String key, int seconds) async {
    final durations = readAll(accountKey)..[key] = seconds;
    if (!await _prefs.setString(_key(accountKey), jsonEncode(durations))) {
      throw StateError('No se pudo guardar la duración');
    }
  }

  Future<void> deleteAccount(String accountKey) async {
    final key = _key(accountKey);
    if (!await _prefs.remove(key)) {
      throw StateError('No se pudieron borrar las duraciones');
    }
  }
}
