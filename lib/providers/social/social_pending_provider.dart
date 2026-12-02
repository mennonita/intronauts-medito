import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Envíos sin confirmar (CM-45), guardados en el teléfono para que un
/// reintento use la misma llave aunque la app se haya cerrado.
final socialPendingProvider =
    NotifierProvider<SocialPendingNotifier, List<SocialPendingItem>>(
      SocialPendingNotifier.new,
    );

class SocialPendingNotifier extends Notifier<List<SocialPendingItem>> {
  @override
  List<SocialPendingItem> build() {
    ref.watch(socialGenerationProvider);
    final raw = _prefs?.getString(SharedPreferenceConstants.socialPendingItems);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (m) => SocialPendingItem.tryParse(Map<String, dynamic>.from(m)),
            )
            .whereType<SocialPendingItem>()
            .toList();
      }
    } catch (e) {
      AppLogger.w('SOCIAL', 'Ignoring unreadable pending items: $e');
    }
    return const [];
  }

  SharedPreferences? get _prefs {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  /// Guarda o reemplaza (misma llave) un envío pendiente.
  void upsert(SocialPendingItem item) {
    _save([
      for (final other in state)
        if (other.clientKey != item.clientKey) other,
      item,
    ]);
  }

  void remove(String clientKey) {
    if (!state.any((item) => item.clientKey == clientKey)) return;
    _save(state.where((item) => item.clientKey != clientKey).toList());
  }

  void _save(List<SocialPendingItem> items) {
    state = items;
    final prefs = _prefs;
    if (prefs == null) return;
    if (items.isEmpty) {
      prefs.remove(SharedPreferenceConstants.socialPendingItems);
    } else {
      prefs.setString(
        SharedPreferenceConstants.socialPendingItems,
        jsonEncode(items.map((item) => item.toJson()).toList()),
      );
    }
  }
}
