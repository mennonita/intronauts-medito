import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Secciones de comunidad activas en esta instalación.
///
/// Empieza con la última respuesta guardada (para no parpadear al abrir) y
/// la confirma con `GET /features`. Si la petición falla, todo queda en falso
/// y la app se ve como siempre.
final featuresProvider = NotifierProvider<FeaturesNotifier, CommunityFeatures>(
  FeaturesNotifier.new,
);

class FeaturesNotifier extends Notifier<CommunityFeatures> {
  Future<void>? _inFlight;

  @override
  CommunityFeatures build() {
    final cached = _readCache();
    unawaited(Future.microtask(refresh));
    return cached;
  }

  SharedPreferences? get _prefs {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  CommunityFeatures _readCache() {
    final raw = _prefs?.getString(
      SharedPreferenceConstants.communityFeaturesCache,
    );
    if (raw == null) return CommunityFeatures.none;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return CommunityFeatures.fromJson(decoded);
      }
    } catch (e) {
      AppLogger.w('COMMUNITY', 'Ignoring unreadable features cache: $e');
    }
    return CommunityFeatures.none;
  }

  /// Vuelve a preguntar al servidor. Dos llamadas seguidas comparten la misma
  /// petición.
  Future<void> refresh() => _inFlight ??= _fetch().whenComplete(() {
    _inFlight = null;
  });

  Future<void> _fetch() async {
    try {
      final features = await ref
          .read(communityRepositoryProvider)
          .fetchFeatures();
      if (!ref.mounted) return;
      state = features;
      await _prefs?.setString(
        SharedPreferenceConstants.communityFeaturesCache,
        jsonEncode(features.toJson()),
      );
    } catch (e) {
      AppLogger.d('COMMUNITY', 'Features unavailable, hiding sections: $e');
      if (!ref.mounted) return;
      state = CommunityFeatures.none;
    }
  }
}
