import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clave de marca usada para aislar la caché de `/features` (inyectable en pruebas).
final featuresBrandKeyProvider = Provider<String>((ref) => brandFileSlug());

/// Secciones de comunidad activas en esta instalación.
///
/// Empieza con la última respuesta guardada para la misma marca y cuenta (para
/// no parpadear al abrir) y la confirma con `GET /features`. Si la petición
/// falla, todo queda en falso y la app se ve como siempre.
final featuresProvider = NotifierProvider<FeaturesNotifier, CommunityFeatures>(
  FeaturesNotifier.new,
);

class FeaturesNotifier extends Notifier<CommunityFeatures> {
  Future<void>? _inFlight;
  int _requestGeneration = 0;
  String _activeBrandKey = '';
  String _activeUserId = '';

  @override
  CommunityFeatures build() {
    final brandKey = ref.watch(featuresBrandKeyProvider);
    final userId = ref.watch(
      meProvider.select((s) => s.value?.id.trim() ?? ''),
    );
    _activeBrandKey = brandKey;
    _activeUserId = userId;
    _requestGeneration++;
    _inFlight = null;

    try {
      final http = ref.read(httpApiServiceProvider);
      void onEpochChanged(int _) {
        _requestGeneration++;
        _inFlight = null;
        if (ref.mounted) {
          state = CommunityFeatures.none;
        }
      }

      http.addAuthEpochListener(onEpochChanged);
      ref.onDispose(() => http.removeAuthEpochListener(onEpochChanged));
    } catch (_) {
      // En pruebas con mocks parciales sin listener de authEpoch se omite el gancho.
    }

    final cached = _readCache(brandKey: brandKey, userId: userId);
    final expectedGeneration = _requestGeneration;
    unawaited(
      Future.microtask(() async {
        if (!ref.mounted || expectedGeneration != _requestGeneration) return;
        await refresh();
      }),
    );
    return cached;
  }

  SharedPreferences? get _prefs {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  CommunityFeatures _readCache({
    required String brandKey,
    required String userId,
  }) {
    final raw = _prefs?.getString(
      SharedPreferenceConstants.communityFeaturesCache,
    );
    if (raw == null) return CommunityFeatures.none;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return CommunityFeatures.none;
      }
      final hasEnvelope =
          decoded.containsKey('brand') &&
          decoded.containsKey('userId') &&
          decoded['features'] is Map;
      if (hasEnvelope) {
        final cachedBrand = decoded['brand']?.toString() ?? '';
        final cachedUserId = decoded['userId']?.toString() ?? '';
        if (cachedBrand != brandKey || cachedUserId != userId) {
          return CommunityFeatures.none;
        }
        return CommunityFeatures.fromJson(
          Map<String, dynamic>.from(decoded['features'] as Map),
        );
      }
      // Caché heredada sin sobre de marca/cuenta: se ignora cuando hay cuenta activa
      // para nunca filtrar banderas entre cuentas o marcas.
      if (userId.isNotEmpty) {
        return CommunityFeatures.none;
      }
      return CommunityFeatures.fromJson(decoded);
    } catch (e) {
      AppLogger.w('COMMUNITY', 'Ignoring unreadable features cache: $e');
    }
    return CommunityFeatures.none;
  }

  /// Vuelve a preguntar al servidor. Dos llamadas seguidas dentro de la misma
  /// generación comparten la misma petición.
  Future<void> refresh() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final generation = _requestGeneration;
    final brandKey = _activeBrandKey;
    final userId = _activeUserId;
    late final Future<void> run;
    run = _fetch(generation: generation, brandKey: brandKey, userId: userId)
        .whenComplete(() {
          if (identical(_inFlight, run)) {
            _inFlight = null;
          }
        });
    _inFlight = run;
    return run;
  }

  Future<void> _fetch({
    required int generation,
    required String brandKey,
    required String userId,
  }) async {
    try {
      final features = await ref
          .read(communityRepositoryProvider)
          .fetchFeatures();
      if (!ref.mounted ||
          generation != _requestGeneration ||
          brandKey != _activeBrandKey ||
          userId != _activeUserId) {
        return;
      }
      state = features;
      final featuresJson = features.toJson();
      await _prefs?.setString(
        SharedPreferenceConstants.communityFeaturesCache,
        jsonEncode({
          ...featuresJson,
          'brand': brandKey,
          'userId': userId,
          'features': featuresJson,
        }),
      );
    } catch (e) {
      AppLogger.d('COMMUNITY', 'Features unavailable, hiding sections: $e');
      if (!ref.mounted ||
          generation != _requestGeneration ||
          brandKey != _activeBrandKey ||
          userId != _activeUserId) {
        return;
      }
      state = CommunityFeatures.none;
    }
  }
}
