import '../../utils/logger.dart';
import 'dart:convert';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorites_repository.g.dart';

abstract class FavoritesRepository {
  Future<List<FavoriteItem>> loadFavorites();
  Future<void> saveFavorites(List<FavoriteItem> favorites);
  Future<void> syncWithServer(List<FavoriteItem> favorites);
  Future<List<FavoriteItem>> loadFavoritesFromServer();
  bool get hasPendingSync;
  Future<void> setPendingSync(bool pending);

  /// Ids removed on this device that the server may not know about yet,
  /// mapped to when they were removed (ms since epoch).
  Future<Map<String, int>> loadRemovedFavorites();
  Future<void> saveRemovedFavorites(Map<String, int> removed);

  /// Items added on this device that the server has not confirmed yet,
  /// keyed by item id.
  Future<Map<String, FavoriteItem>> loadPendingAddedFavorites();
  Future<void> savePendingAddedFavorites(Map<String, FavoriteItem> added);

  /// Forgets this device's copy (favourites and pending mutations) without
  /// touching the server. Used on sign-out and account switches.
  Future<void> clearLocal();
}

class FavoritesRepositoryImpl implements FavoritesRepository {
  final HttpApiService _httpApiService;
  final SharedPreferences _prefs;
  final String? Function()? _activeUserIdProvider;
  final void Function(List<FavoriteItem> reloaded)? _onStateVersionConflict;

  static const stateVersionKey = 'favorites_state_version';
  static const pendingAddedKey = 'favorites_pending_added';
  static const scopedKeyPrefix = 'favorites_u_';
  static const legacyOwnerKey = 'favorites_legacy_owner_user_id';
  static const legacySealedKey = 'favorites_legacy_sealed';
  static const _legacySealedSentinel = '__legacy_sealed__';
  static const _maxConflictRetries = 3;

  static const _baseKeys = <String>[
    SharedPreferenceConstants.favorites,
    SharedPreferenceConstants.removedFavorites,
    pendingAddedKey,
    SharedPreferenceConstants.favoritesPendingSync,
    stateVersionKey,
  ];

  FavoritesRepositoryImpl({
    required HttpApiService httpApiService,
    required SharedPreferences prefs,
    String? Function()? activeUserIdProvider,
    void Function(List<FavoriteItem> reloaded)? onStateVersionConflict,
  }) : _httpApiService = httpApiService,
       _prefs = prefs,
       _activeUserIdProvider = activeUserIdProvider,
       _onStateVersionConflict = onStateVersionConflict;

  /// Identificador de la cuenta activa que aísla las claves en SharedPreferences.
  String? get activeUserId {
    final provided = _activeUserIdProvider?.call()?.trim();
    if (provided != null && provided.isNotEmpty) return provided;
    final serverId = _prefs
        .getString(SharedPreferenceConstants.serverUserId)
        ?.trim();
    if (serverId != null && serverId.isNotEmpty) return serverId;
    final localId = _prefs.getString(SharedPreferenceConstants.userId)?.trim();
    if (localId != null && localId.isNotEmpty) return localId;
    return null;
  }

  static String scopedKeyFor(String baseKey, String userId) =>
      '$scopedKeyPrefix${userId}_$baseKey';

  /// Impide que una cuenta recuperada o cambiada herede claves heredadas sin ámbito
  /// pertenecientes a la cuenta anónima previa.
  static Future<void> sealLegacyFavoritesForAccountSwitch(
    SharedPreferences prefs, {
    String? previousUserId,
  }) async {
    await prefs.setBool(legacySealedKey, true);
    if (prefs.containsKey(legacyOwnerKey)) return;
    final trimmed = previousUserId?.trim();
    await prefs.setString(
      legacyOwnerKey,
      (trimmed != null && trimmed.isNotEmpty) ? trimmed : _legacySealedSentinel,
    );
  }

  bool _hasScopedKeysForOtherUser(String userId, {String? allowedAliasId}) {
    final ownPrefix = '$scopedKeyPrefix${userId}_';
    final aliasPrefix =
        (allowedAliasId != null && allowedAliasId.isNotEmpty)
        ? '$scopedKeyPrefix${allowedAliasId}_'
        : null;
    for (final key in _prefs.getKeys()) {
      if (key.startsWith(scopedKeyPrefix) &&
          !key.startsWith(ownPrefix) &&
          (aliasPrefix == null || !key.startsWith(aliasPrefix))) {
        return true;
      }
    }
    return false;
  }

  bool _canFallbackToLegacyFor(String userId) {
    final isSealed = _prefs.getBool(legacySealedKey) == true;
    final owner = _prefs.getString(legacyOwnerKey)?.trim();
    final localId = _prefs.getString(SharedPreferenceConstants.userId)?.trim();
    final serverId = _prefs
        .getString(SharedPreferenceConstants.serverUserId)
        ?.trim();
    final hasLocal = localId != null && localId.isNotEmpty;
    final hasServer = serverId != null && serverId.isNotEmpty;

    if (owner != null && owner.isNotEmpty) {
      if (owner == _legacySealedSentinel) return false;
      if (owner == userId) return true;
      // Antes de cualquier cambio de cuenta, la misma cuenta anónima inicial
      // puede operar con su client_id local y su serverUserId (me.id).
      if (!isSealed &&
          hasLocal &&
          hasServer &&
          ((owner == localId && userId == serverId) ||
              (owner == serverId && userId == localId))) {
        return true;
      }
      return false;
    }

    if (isSealed) {
      return false;
    }

    final allowedAlias = (hasLocal && hasServer)
        ? (userId == serverId
              ? localId
              : (userId == localId ? serverId : null))
        : null;
    if (_hasScopedKeysForOtherUser(userId, allowedAliasId: allowedAlias)) {
      return false;
    }

    if (!hasLocal && !hasServer) {
      return true;
    }
    if (hasLocal && userId == localId) return true;
    if (hasServer && userId == serverId) return true;
    return false;
  }

  String? _resolveReadKey(String baseKey, {String? userId}) {
    final resolvedUser = userId ?? activeUserId;
    if (resolvedUser == null) return baseKey;
    final scoped = scopedKeyFor(baseKey, resolvedUser);
    if (_prefs.containsKey(scoped)) return scoped;
    if (_canFallbackToLegacyFor(resolvedUser) && _prefs.containsKey(baseKey)) {
      return baseKey;
    }
    return null;
  }

  String _writeKeyFor(String baseKey, {String? userId}) {
    final resolvedUser = userId ?? activeUserId;
    if (resolvedUser == null) return baseKey;
    return scopedKeyFor(baseKey, resolvedUser);
  }

  Future<void> _claimLegacyOwnerIfUnset(String? userId) async {
    if (userId == null || _prefs.containsKey(legacyOwnerKey)) return;
    final owner = _canFallbackToLegacyFor(userId)
        ? userId
        : _legacySealedSentinel;
    await _prefs.setString(legacyOwnerKey, owner);
  }

  /// Última `stateVersion` confirmada por el servidor para favoritos.
  int? get stateVersion => _stateVersionFor(activeUserId);

  int? _stateVersionFor(String? userId) {
    final key = _resolveReadKey(stateVersionKey, userId: userId);
    if (key == null) return null;
    return _prefs.getInt(key);
  }

  Future<void> _persistStateVersion(
    Map<String, dynamic> response, {
    String? userId,
  }) async {
    final raw = response['stateVersion'] ?? response['state_version'];
    if (raw is num && raw.toInt() >= 0) {
      final resolvedUser = userId ?? activeUserId;
      await _claimLegacyOwnerIfUnset(resolvedUser);
      await _prefs.setInt(
        _writeKeyFor(stateVersionKey, userId: resolvedUser),
        raw.toInt(),
      );
    }
  }

  @override
  Future<List<FavoriteItem>> loadFavorites() async {
    final key = _resolveReadKey(SharedPreferenceConstants.favorites);
    if (key == null) return [];
    final favoritesJson = _prefs.getString(key);
    if (favoritesJson == null) return [];

    final List<dynamic> jsonList = json.decode(favoritesJson);
    return jsonList.map((json) => FavoriteItem.fromJson(json)).toList();
  }

  @override
  Future<void> saveFavorites(List<FavoriteItem> favorites) async {
    final resolvedUser = activeUserId;
    await _claimLegacyOwnerIfUnset(resolvedUser);
    final jsonList = favorites.map((item) => item.toJson()).toList();
    await _prefs.setString(
      _writeKeyFor(SharedPreferenceConstants.favorites, userId: resolvedUser),
      json.encode(jsonList),
    );
  }

  @override
  Future<Map<String, int>> loadRemovedFavorites() async {
    final key = _resolveReadKey(SharedPreferenceConstants.removedFavorites);
    if (key == null) return {};
    final removedJson = _prefs.getString(key);
    if (removedJson == null) return {};

    final Map<String, dynamic> decoded = json.decode(removedJson);
    return decoded.map((id, removedAt) => MapEntry(id, removedAt as int));
  }

  @override
  Future<void> saveRemovedFavorites(Map<String, int> removed) async {
    final resolvedUser = activeUserId;
    await _claimLegacyOwnerIfUnset(resolvedUser);
    final key = _writeKeyFor(
      SharedPreferenceConstants.removedFavorites,
      userId: resolvedUser,
    );
    if (removed.isEmpty) {
      if (resolvedUser != null &&
          _canFallbackToLegacyFor(resolvedUser) &&
          _prefs.containsKey(SharedPreferenceConstants.removedFavorites)) {
        await _prefs.setString(key, '{}');
        return;
      }
      await _prefs.remove(key);
      return;
    }
    await _prefs.setString(key, json.encode(removed));
  }

  @override
  Future<Map<String, FavoriteItem>> loadPendingAddedFavorites() async {
    final key = _resolveReadKey(pendingAddedKey);
    if (key == null) return {};
    final addedJson = _prefs.getString(key);
    if (addedJson == null) return {};

    final decoded = json.decode(addedJson);
    if (decoded is! Map<String, dynamic>) return {};
    final result = <String, FavoriteItem>{};
    for (final entry in decoded.entries) {
      if (entry.value is Map) {
        result[entry.key] = FavoriteItem.fromJson(
          (entry.value as Map).cast<String, dynamic>(),
        );
      }
    }
    return result;
  }

  @override
  Future<void> savePendingAddedFavorites(
    Map<String, FavoriteItem> added,
  ) async {
    final resolvedUser = activeUserId;
    await _claimLegacyOwnerIfUnset(resolvedUser);
    final key = _writeKeyFor(pendingAddedKey, userId: resolvedUser);
    if (added.isEmpty) {
      if (resolvedUser != null &&
          _canFallbackToLegacyFor(resolvedUser) &&
          _prefs.containsKey(pendingAddedKey)) {
        await _prefs.setString(key, '{}');
        return;
      }
      await _prefs.remove(key);
      return;
    }
    final encoded = <String, dynamic>{
      for (final entry in added.entries) entry.key: entry.value.toJson(),
    };
    await _prefs.setString(key, json.encode(encoded));
  }

  @override
  bool get hasPendingSync {
    final key = _resolveReadKey(SharedPreferenceConstants.favoritesPendingSync);
    if (key == null) return false;
    return _prefs.getBool(key) == true;
  }

  @override
  Future<void> setPendingSync(bool pending) async {
    final resolvedUser = activeUserId;
    await _claimLegacyOwnerIfUnset(resolvedUser);
    final key = _writeKeyFor(
      SharedPreferenceConstants.favoritesPendingSync,
      userId: resolvedUser,
    );
    final bool saved;
    if (pending) {
      saved = await _prefs.setBool(key, true);
    } else if (resolvedUser != null &&
        _canFallbackToLegacyFor(resolvedUser) &&
        _prefs.containsKey(SharedPreferenceConstants.favoritesPendingSync)) {
      saved = await _prefs.setBool(key, false);
    } else {
      saved = await _prefs.remove(key);
    }
    if (!saved) throw StateError('Could not save favorites sync status');
  }

  @override
  Future<void> clearLocal() async {
    final resolvedUser = activeUserId;
    if (resolvedUser != null) {
      for (final base in _baseKeys) {
        await _prefs.remove(scopedKeyFor(base, resolvedUser));
      }
    }
    if (resolvedUser == null || _canFallbackToLegacyFor(resolvedUser)) {
      for (final base in _baseKeys) {
        await _prefs.remove(base);
      }
    }
    await setPendingSync(false);
  }

  int _readHttpAuthEpoch() {
    try {
      return _httpApiService.authEpoch;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<List<FavoriteItem>> loadFavoritesFromServer() async {
    final startUserId = activeUserId;
    final startEpoch = _readHttpAuthEpoch();
    try {
      final response = await _httpApiService.getRequest(
        HTTPConstants.favorites,
      );
      if (activeUserId != startUserId || _readHttpAuthEpoch() != startEpoch) {
        throw const UnauthorizedError();
      }
      await _persistStateVersion(response, userId: startUserId);
      final List<dynamic> jsonList = response['results'] as List<dynamic>;
      final List<FavoriteItemDto> dtos = jsonList
          .map((json) => FavoriteItemDto.fromJson(json))
          .toList();
      return dtos.map((dto) => FavoriteItem.fromDto(dto)).toList();
    } catch (e) {
      AppLogger.e('FAVORITES', 'Error loading favorites from server: $e');
      rethrow;
    }
  }

  List<Map<String, dynamic>> _encodeItemsPayload(List<FavoriteItem> favorites) {
    return favorites
        .map(
          (item) => {
            'id': item.id,
            'type': item.type.name,
            'timestamp': item.timestamp,
          },
        )
        .toList();
  }

  List<FavoriteItem> _reapplyPendingMutations({
    required List<FavoriteItem> remote,
    required Map<String, FavoriteItem> pendingAdded,
    required Map<String, int> pendingRemoved,
  }) {
    final merged = <String, FavoriteItem>{
      for (final item in remote) item.id: item,
    };
    for (final removedId in pendingRemoved.keys) {
      if (!pendingAdded.containsKey(removedId)) {
        merged.remove(removedId);
      }
    }
    for (final entry in pendingAdded.entries) {
      final existing = merged[entry.key];
      if (existing == null || entry.value.timestamp >= existing.timestamp) {
        merged[entry.key] = entry.value;
      }
    }
    final result = merged.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return result;
  }

  Future<bool> _clearConfirmedPendingMutations({
    required Map<String, FavoriteItem> confirmedAdded,
    required Map<String, int> confirmedRemoved,
  }) async {
    final latestAdded = await loadPendingAddedFavorites();
    if (confirmedAdded.isNotEmpty && latestAdded.isNotEmpty) {
      final remainingAdded = Map<String, FavoriteItem>.from(latestAdded)
        ..removeWhere((id, item) {
          final confirmed = confirmedAdded[id];
          return confirmed != null && item.timestamp <= confirmed.timestamp;
        });
      if (remainingAdded.length != latestAdded.length) {
        await savePendingAddedFavorites(remainingAdded);
      }
    }

    final latestRemoved = await loadRemovedFavorites();
    if (confirmedRemoved.isNotEmpty && latestRemoved.isNotEmpty) {
      final remainingRemoved = Map<String, int>.from(latestRemoved)
        ..removeWhere((id, removedAt) {
          final confirmedAt = confirmedRemoved[id];
          return confirmedAt != null && removedAt <= confirmedAt;
        });
      if (remainingRemoved.length != latestRemoved.length) {
        await saveRemovedFavorites(remainingRemoved);
      }
    }

    final afterAdded = await loadPendingAddedFavorites();
    final afterRemoved = await loadRemovedFavorites();
    return afterAdded.isNotEmpty || afterRemoved.isNotEmpty;
  }

  @override
  Future<void> syncWithServer(List<FavoriteItem> favorites) async {
    final startUserId = activeUserId;
    final startEpoch = _readHttpAuthEpoch();
    bool isSessionCurrent() =>
        activeUserId == startUserId && _readHttpAuthEpoch() == startEpoch;

    final snapshotAdded = Map<String, FavoriteItem>.from(
      await loadPendingAddedFavorites(),
    );
    if (!isSessionCurrent()) return;
    final snapshotRemoved = Map<String, int>.from(await loadRemovedFavorites());
    if (!isSessionCurrent()) return;
    var candidate = List<FavoriteItem>.of(favorites);
    var resolvedConflict = false;

    for (var attempt = 0; attempt <= _maxConflictRetries; attempt++) {
      if (!isSessionCurrent()) return;
      final itemsPayload = _encodeItemsPayload(candidate);
      final expectedVersion = _stateVersionFor(startUserId);
      final dynamic requestBody = expectedVersion == null
          ? itemsPayload
          : {'items': itemsPayload, 'stateVersion': expectedVersion};

      try {
        if (!isSessionCurrent()) return;
        // The server stores only id/type/timestamp and looks titles up from
        // content itself, so display text is never sent.
        final response = await _httpApiService.postRequest(
          HTTPConstants.favorites,
          body: requestBody,
        );
        if (!isSessionCurrent()) return;
        await _persistStateVersion(response, userId: startUserId);
        if (!isSessionCurrent()) return;
        final hasRemaining = await _clearConfirmedPendingMutations(
          confirmedAdded: snapshotAdded,
          confirmedRemoved: snapshotRemoved,
        );
        if (!isSessionCurrent()) return;
        if (resolvedConflict) {
          await saveFavorites(candidate);
        }
        if (!isSessionCurrent()) return;
        if (!hasRemaining) {
          await setPendingSync(false);
        }
        if (!isSessionCurrent()) return;
        if (resolvedConflict) {
          _onStateVersionConflict?.call(candidate);
        }
        return;
      } on ApiRejectedError catch (e) {
        if (!isSessionCurrent()) return;
        if (e.statusCode != 409 || e.code != 'state_version_conflict') {
          AppLogger.e('FAVORITES', 'Error syncing favorites with server: $e');
          rethrow;
        }
        AppLogger.w(
          'FAVORITES',
          'state_version_conflict al sincronizar favoritos; fusionando cambios locales pendientes',
        );
      } on ConflictError {
        if (!isSessionCurrent()) return;
        AppLogger.w(
          'FAVORITES',
          'Conflicto 409 al sincronizar favoritos; fusionando cambios locales pendientes',
        );
      } catch (e) {
        if (!isSessionCurrent()) return;
        AppLogger.e('FAVORITES', 'Error syncing favorites with server: $e');
        rethrow;
      }

      if (!isSessionCurrent()) return;
      final List<FavoriteItem> remote;
      try {
        remote = await loadFavoritesFromServer();
      } on UnauthorizedError {
        if (!isSessionCurrent()) return;
        rethrow;
      }
      if (!isSessionCurrent()) return;
      final latestAdded = await loadPendingAddedFavorites();
      if (!isSessionCurrent()) return;
      final latestRemoved = await loadRemovedFavorites();
      if (!isSessionCurrent()) return;

      if (latestAdded.isEmpty && latestRemoved.isEmpty) {
        await saveFavorites(remote);
        if (!isSessionCurrent()) return;
        await setPendingSync(false);
        if (!isSessionCurrent()) return;
        _onStateVersionConflict?.call(remote);
        return;
      }

      candidate = _reapplyPendingMutations(
        remote: remote,
        pendingAdded: latestAdded,
        pendingRemoved: latestRemoved,
      );
      snapshotAdded
        ..clear()
        ..addAll(latestAdded);
      snapshotRemoved
        ..clear()
        ..addAll(latestRemoved);
      resolvedConflict = true;
      if (!isSessionCurrent()) return;
      await saveFavorites(candidate);
      if (!isSessionCurrent()) return;
      await setPendingSync(true);
      if (!isSessionCurrent()) return;

      if (attempt == _maxConflictRetries) {
        throw const ApiRejectedError(
          statusCode: 409,
          code: 'state_version_conflict',
        );
      }
    }
  }
}

@riverpod
FavoritesRepository favoritesRepository(Ref ref) {
  String? resolveActiveUserId() {
    if (!ref.mounted) return null;
    try {
      final meAsync = ref.read(meProvider);
      if (!meAsync.isLoading) {
        final meId = meAsync.value?.id.trim();
        if (meId != null && meId.isNotEmpty) return meId;
      }
    } catch (_) {
      // meProvider may not be available in isolated unit tests.
    }
    return null;
  }

  return FavoritesRepositoryImpl(
    httpApiService: ref.watch(httpApiServiceProvider),
    prefs: ref.read(sharedPreferencesProvider),
    activeUserIdProvider: resolveActiveUserId,
    onStateVersionConflict: (reconciled) {
      if (ref.mounted) {
        ref
            .read(favoritesNotifierProvider.notifier)
            .applyReconciledFavorites(reconciled);
      }
    },
  );
}
