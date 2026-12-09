import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:medito/utils/favorites_merger.dart';
import '../../utils/logger.dart';

/// How long a removal is remembered if the server never confirms it. Past
/// this, a server copy is trusted again (e.g. re-added on another device).
const _removedFavoriteTtl = Duration(days: 30);

class FavoritesNotifier extends AsyncNotifier<List<FavoriteItem>> {
  // Not final: invalidating the provider re-runs build() on this instance.
  late FavoritesRepository _repository;

  // Bumped by every build and by [clearLocal]. A server fetch that started
  // before either belongs to a superseded list (e.g. the previous account)
  // and must not write it back.
  int _generation = 0;
  int _editRevision = 0;
  bool _pausedForSessionRecovery = false;
  ({List<FavoriteItem> favorites, int generation, Future<void> saved})?
  _pendingPost;
  ({List<FavoriteItem> favorites, int generation, Future<void> saved})?
  _activePost;
  Future<void>? _postInFlight;
  final Set<String> _pendingRemovedIds = <String>{};

  @visibleForTesting
  bool get isPausedForSessionRecovery => _pausedForSessionRecovery;

  @override
  Future<List<FavoriteItem>> build() async {
    _pausedForSessionRecovery = false;
    _repository = ref.read(favoritesRepositoryProvider);
    final generation = ++_generation;
    final local = await _repository.loadFavorites();
    if (_pausedForSessionRecovery || generation != _generation) return const [];
    // Kick off the server merge in the background — by the time it
    // resolves, build() has already returned, so writing to `state` is
    // a normal post-build update that re-renders watchers if the merged
    // list differs from the local list.
    if (_repository.hasPendingSync) {
      unawaited(_queuePost(local));
    } else {
      unawaited(_fetchAndMergeFromServer());
    }
    return local;
  }

  bool _isStale(int generation) =>
      !ref.mounted || _pausedForSessionRecovery || generation != _generation;

  Future<void> _fetchAndMergeFromServer() async {
    if (_pausedForSessionRecovery) return;
    if (_pendingPost != null) {
      await _flushPosts();
      return;
    }
    final revision = _editRevision;
    final fetchStartedAt = DateTime.now().millisecondsSinceEpoch;
    final generation = _generation;
    try {
      final serverFavorites = await _repository.loadFavoritesFromServer();
      if (_isStale(generation)) return;
      // Read after the fetch so removals made while it was in flight count.
      final removed = await _repository.loadRemovedFavorites();
      if (_isStale(generation) ||
          _pendingPost != null ||
          revision != _editRevision) {
        return;
      }
      final currentLocalFavorites = state.value ?? [];
      final mergedFavorites = mergeFavoriteLists(
        currentLocalFavorites,
        serverFavorites,
        removedIds: removed,
      );

      // Update state only if merged list differs from current state
      // to avoid unnecessary rebuilds
      if (!listEquals(state.value, mergedFavorites)) {
        state = AsyncValue.data(mergedFavorites);
      }

      // Save the potentially updated merged list locally
      await _repository.saveFavorites(mergedFavorites);
      if (_isStale(generation)) return;

      await _forgetConfirmedRemovals(removed, serverFavorites, fetchStartedAt);
      if (_isStale(generation)) return;

      // The server is behind (a removal or add never reached it) — push the
      // merged list so it catches up instead of resurrecting items next time.
      final serverIds = serverFavorites.map((f) => f.id).toSet();
      final mergedIds = mergedFavorites.map((f) => f.id).toSet();
      if (!setEquals(serverIds, mergedIds)) {
        await syncWithServer(allowEmpty: true);
      }
    } catch (e) {
      // If server fetch fails, log it but keep the current (local) state.
      AppLogger.e(
        'FAVORITES',
        'Failed to load or merge favorites from server: $e',
      );
      // Do not change state to error here, local data is still valid.
    }
  }

  /// Drops removals the server has caught up on (absent from a fetch that
  /// started after the removal), plus any older than [_removedFavoriteTtl].
  Future<void> _forgetConfirmedRemovals(
    Map<String, int> removed,
    List<FavoriteItem> serverFavorites,
    int fetchStartedAt,
  ) async {
    if (removed.isEmpty) return;
    final serverIds = serverFavorites.map((f) => f.id).toSet();
    final expiredBefore =
        DateTime.now().millisecondsSinceEpoch -
        _removedFavoriteTtl.inMilliseconds;

    // Re-read so removals made since the fetch started aren't lost.
    final latest = await _repository.loadRemovedFavorites();
    final remaining = Map<String, int>.from(latest)
      ..removeWhere((id, removedAt) {
        final confirmed =
            removedAt <= fetchStartedAt && !serverIds.contains(id);
        return confirmed || removedAt < expiredBefore;
      });
    if (remaining.length != latest.length) {
      await _repository.saveRemovedFavorites(remaining);
    }
  }

  /// Pull-to-refresh entry point.
  Future<void> refreshFromServer() => _fetchAndMergeFromServer();

  /// Pausa y limpia los favoritos en memoria antes de rotar credenciales durante
  /// la recuperación de sesión, manteniendo la lista vacía e inactiva hasta que
  /// `/me` confirme la nueva cuenta y reconstruya el notifier.
  void pauseForSessionRecovery() {
    _pausedForSessionRecovery = true;
    _generation++;
    _pendingPost = null;
    _activePost = null;
    _pendingRemovedIds.clear();
    state = const AsyncValue.data(<FavoriteItem>[]);
  }

  /// Drops the local favourites (sign-out, or signing in as a different
  /// account) so they can't be merged into, and uploaded to, whichever
  /// account signs in next. The server copy is left alone: it still belongs
  /// to the previous account and comes back when that account signs in.
  Future<void> clearLocal() async {
    _pausedForSessionRecovery = false;
    _generation++;
    _pendingPost = null;
    _activePost = null;
    _pendingRemovedIds.clear();
    state = const AsyncValue.data([]);
    // Read directly: build() may not have run (or finished) yet.
    await ref.read(favoritesRepositoryProvider).clearLocal();
  }

  /// Applies a server-reconciled favorite list after a 409 version conflict
  /// without discarding newer local edits that arrived while syncing.
  void applyReconciledFavorites(List<FavoriteItem> reconciled) {
    if (!ref.mounted || _pausedForSessionRecovery) return;
    if (_pendingPost != null && !identical(_pendingPost, _activePost)) {
      final current = state.value ?? const <FavoriteItem>[];
      final currentById = <String, FavoriteItem>{
        for (final item in current) item.id: item,
      };
      for (final remoteItem in reconciled) {
        if (_pendingRemovedIds.contains(remoteItem.id)) continue;
        final localItem = currentById[remoteItem.id];
        if (localItem == null || remoteItem.timestamp > localItem.timestamp) {
          currentById[remoteItem.id] = remoteItem;
        }
      }
      final merged = currentById.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      if (!listEquals(state.value, merged)) {
        state = AsyncValue.data(merged);
      }
      _pendingPost = (
        favorites: List.of(merged),
        generation: _pendingPost!.generation,
        saved: _pendingPost!.saved,
      );
      return;
    }
    if (!listEquals(state.value, reconciled)) {
      state = AsyncValue.data(List.of(reconciled));
    }
  }

  /// Pushes the current local list up to the server. Best-effort; merge logic
  /// on next launch will reconcile if this fails.
  ///
  /// An empty list is only pushed when [allowEmpty] is set (i.e. the user
  /// removed their last favourite) so a not-yet-loaded list can never wipe
  /// the server copy.
  Future<void> syncWithServer({bool allowEmpty = false}) async {
    if (_pausedForSessionRecovery || !state.hasValue) return;
    final currentFavorites = state.value!;
    if (currentFavorites.isEmpty && !allowEmpty) return;
    await _queuePost(currentFavorites);
  }

  Future<void> _queuePost(List<FavoriteItem> favorites) {
    if (_pendingPost?.generation == _generation &&
        listEquals(_pendingPost?.favorites, favorites)) {
      return _flushPosts();
    }
    _pendingPost = (
      favorites: List.of(favorites),
      generation: _generation,
      saved: _repository.setPendingSync(true),
    );
    return _flushPosts();
  }

  Future<void> _flushPosts() =>
      _postInFlight ??= _sendPending().whenComplete(() {
        _postInFlight = null;
      });

  Future<void> _sendPending() async {
    while (_pendingPost != null) {
      final pending = _pendingPost!;
      final repository = _repository;
      _activePost = pending;
      try {
        await pending.saved;
        if (!identical(_pendingPost, pending)) continue;
        if (_isStale(pending.generation)) return;
        await repository.syncWithServer(pending.favorites);
        if (!_isStale(pending.generation) && identical(_pendingPost, pending)) {
          _pendingPost = null;
          _pendingRemovedIds.clear();
          await repository.setPendingSync(false);
        }
      } catch (e) {
        AppLogger.e('FAVORITES', 'Failed to sync favorites with server', e);
        if (identical(_pendingPost, pending)) return;
      } finally {
        if (identical(_activePost, pending)) {
          _activePost = null;
        }
      }
    }
  }

  /// Adds [item] optimistically. If the local persist fails, the optimistic
  /// state is reverted so the UI doesn't claim a save that never happened.
  /// Server sync is best-effort; its failure does not roll back local state.
  Future<void> addToFavorites(FavoriteItem item) async {
    if (_pausedForSessionRecovery) return;
    final generation = _generation;
    final previousFavorites = state.value ?? [];
    if (previousFavorites.any((fav) => fav.id == item.id)) return;

    final updatedFavorites = [...previousFavorites, item];
    _editRevision++;
    state = AsyncValue.data(updatedFavorites);

    try {
      await _repository.saveFavorites(updatedFavorites);
    } catch (e) {
      AppLogger.e(
        'FAVORITES',
        'Failed to save after adding favorite, reverting: $e',
      );
      if (!_isStale(generation) && identical(state.value, updatedFavorites)) {
        state = AsyncValue.data(previousFavorites);
      }
      return;
    }

    if (_isStale(generation)) return;
    _pendingRemovedIds.remove(item.id);
    await _updatePendingAdded((added) => added[item.id] = item);
    if (_isStale(generation)) return;
    await _updateRemoved((removed) => removed.remove(item.id));

    if (!_isStale(generation)) await syncWithServer(allowEmpty: true);
  }

  /// Removes the favorite with [id] optimistically. Same revert-on-local-
  /// save-failure semantics as [addToFavorites]. The removal is remembered
  /// until the server confirms it, so a stale server copy can't bring the
  /// item back.
  Future<void> removeFromFavorites(String id) async {
    if (_pausedForSessionRecovery) return;
    final generation = _generation;
    final previousFavorites = state.value ?? [];
    final updatedFavorites = previousFavorites
        .where((item) => item.id != id)
        .toList();

    if (updatedFavorites.length == previousFavorites.length) return;

    _editRevision++;
    state = AsyncValue.data(updatedFavorites);

    try {
      await _repository.saveFavorites(updatedFavorites);
    } catch (e) {
      AppLogger.e(
        'FAVORITES',
        'Failed to save after removing favorite, reverting: $e',
      );
      if (!_isStale(generation) && identical(state.value, updatedFavorites)) {
        state = AsyncValue.data(previousFavorites);
      }
      return;
    }

    if (_isStale(generation)) return;
    _pendingRemovedIds.add(id);
    await _updatePendingAdded((added) => added.remove(id));
    if (_isStale(generation)) return;
    await _updateRemoved(
      (removed) => removed[id] = DateTime.now().millisecondsSinceEpoch,
    );

    if (!_isStale(generation)) await syncWithServer(allowEmpty: true);
  }

  Future<void> _updatePendingAdded(
    void Function(Map<String, FavoriteItem>) change,
  ) async {
    try {
      final added = await _repository.loadPendingAddedFavorites();
      change(added);
      await _repository.savePendingAddedFavorites(added);
    } catch (e) {
      AppLogger.e('FAVORITES', 'Failed to update pending added favorites: $e');
    }
  }

  Future<void> _updateRemoved(void Function(Map<String, int>) change) async {
    try {
      final removed = await _repository.loadRemovedFavorites();
      change(removed);
      await _repository.saveRemovedFavorites(removed);
    } catch (e) {
      AppLogger.e('FAVORITES', 'Failed to update removed favorites: $e');
    }
  }
}

final favoritesNotifierProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<FavoriteItem>>(
      FavoritesNotifier.new,
    );
