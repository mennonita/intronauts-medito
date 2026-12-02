import 'dart:async';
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
///
/// Cada uno lleva la cuenta que lo escribió (CM-64). Solo se muestran los de
/// la cuenta confirmada por `meProvider`; mientras no se sepa cuál es, no se
/// muestra ninguno. Al guardar, los de otras cuentas se descartan.
final socialPendingProvider =
    NotifierProvider<SocialPendingNotifier, List<SocialPendingItem>>(
      SocialPendingNotifier.new,
    );

class SocialPendingNotifier extends Notifier<List<SocialPendingItem>> {
  @override
  List<SocialPendingItem> build() {
    ref.watch(socialGenerationProvider);
    final account = ref.watch(socialAccountIdProvider);
    if (account == null) return const [];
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
            .where((item) => item.owner == account)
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

  /// Guarda o reemplaza (misma llave) un envío pendiente de la cuenta
  /// actual. Sin cuenta confirmada queda solo en memoria.
  void upsert(SocialPendingItem item) {
    final account = ref.read(socialAccountIdProvider);
    _save([
      for (final other in state)
        if (other.clientKey != item.clientKey) other,
      item.ownedBy(account),
    ], persist: account != null);
  }

  void remove(String clientKey) {
    if (!state.any((item) => item.clientKey == clientKey)) return;
    _save(state.where((item) => item.clientKey != clientKey).toList());
  }

  void _save(List<SocialPendingItem> items, {bool persist = true}) {
    state = items;
    final prefs = _prefs;
    if (prefs == null || !persist) return;
    const key = SharedPreferenceConstants.socialPendingItems;
    final encoded = items.isEmpty
        ? null
        : jsonEncode(items.map((item) => item.toJson()).toList());
    // En fila con el borrado de `clearAll` (CM-77); se revisa la respuesta.
    unawaited(
      ref.read(socialPendingStorageProvider).run(() async {
        try {
          final ok = encoded == null
              ? await prefs.remove(key)
              : await prefs.setString(key, encoded);
          if (!ok) AppLogger.w('SOCIAL', 'Pending items were not saved');
        } catch (e) {
          AppLogger.w('SOCIAL', 'Could not save pending items: $e');
        }
      }),
    );
  }
}
