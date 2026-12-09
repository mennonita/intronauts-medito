import 'dart:async';
import 'dart:convert';

import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/models.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

part 'track_repository.g.dart';

typedef RenderedTrack = ({String url, int durationMs, String fileId});

const _localTrackPresetsPrefix = 'track_modular_presets_';
const _pendingTrackPresetsPrefix = 'track_modular_presets_pending_';
const _presetUuid = Uuid();
final _presetUuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

enum _PendingPresetAction { create, update, delete }

class _PendingPresetMutation {
  const _PendingPresetMutation({
    required this.mutationId,
    required this.action,
    required this.presetId,
    this.preset,
  });

  final String mutationId;
  final _PendingPresetAction action;
  final String presetId;
  final TrackPreset? preset;

  _PendingPresetMutation copyWith({
    String? mutationId,
    _PendingPresetAction? action,
    String? presetId,
    TrackPreset? preset,
  }) => _PendingPresetMutation(
    mutationId: mutationId ?? this.mutationId,
    action: action ?? this.action,
    presetId: presetId ?? this.presetId,
    preset: preset ?? this.preset,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'mutationId': mutationId,
    'action': action.name,
    'presetId': presetId,
    if (preset != null) 'preset': preset!.toJson(),
  };

  static _PendingPresetMutation? fromJson(Map<String, Object?> json) {
    final rawAction = json['action'];
    final rawId = json['presetId'];
    if (rawAction is! String || rawId is! String || rawId.isEmpty) {
      return null;
    }
    final action = switch (rawAction) {
      'create' => _PendingPresetAction.create,
      'update' => _PendingPresetAction.update,
      'delete' => _PendingPresetAction.delete,
      _ => null,
    };
    if (action == null) return null;
    final rawPreset = json['preset'];
    final preset = rawPreset is Map
        ? TrackPreset.fromJson(rawPreset.cast<String, Object?>())
        : null;
    if (action != _PendingPresetAction.delete && preset == null) {
      return null;
    }
    final rawMutationId = json['mutationId'];
    final mutationId = rawMutationId is String && rawMutationId.isNotEmpty
        ? rawMutationId
        : '$rawAction:$rawId';
    return _PendingPresetMutation(
      mutationId: mutationId,
      action: action,
      presetId: rawId,
      preset: preset,
    );
  }
}

abstract class TrackRepository {
  Future<Track> fetchTrack(String trackId);

  Future<RenderedTrack> renderTrack(
    String trackId,
    String partsRevision,
    List<String> partIds,
    List<int> pausesMs, {
    List<Map<String, String?>>? selectedParts,
  });

  Future<List<TrackPreset>> listTrackPresets(String trackId);

  Future<TrackPreset> saveTrackPreset(String trackId, TrackPreset preset);

  Future<void> deleteTrackPreset(String trackId, String presetId);

  Future<List<Track>> fetchTrackFromPreference();

  Future<void> addTrackInPreference(List<Track> trackList);

  Future<void> addCurrentlyPlayingTrackInPreference(Track track);

  Future<void> removeCurrentlyPlayingTrackInPreference();

  Future<Track?> fetchCurrentlyPlayingTrackFromPreference();
}

class TrackRepositoryImpl extends TrackRepository {
  final HttpApiService client;
  final Ref ref;
  final Map<String, Future<void>> _inFlightFlushes = <String, Future<void>>{};
  final Map<String, Future<void>> _queueLocks = <String, Future<void>>{};
  final Map<String, Map<String, _PendingPresetMutation>> _inFlightMutations =
      <String, Map<String, _PendingPresetMutation>>{};
  final Map<String, Map<String, Completer<String?>>> _inFlightCreateCompleters =
      <String, Map<String, Completer<String?>>>{};
  final Map<String, Map<String, String>> _remappedPresetIds =
      <String, Map<String, String>>{};
  final Map<String, Set<String>> _deletedInFlightIds = <String, Set<String>>{};
  final Map<String, Map<String, String>> _latestOpByPresetId =
      <String, Map<String, String>>{};

  TrackRepositoryImpl({required this.ref, required this.client});

  String _scopeKey(String accountId, String trackId) =>
      '$accountId\u0000$trackId';

  void _markInFlight(String scopeKey, _PendingPresetMutation mutation) {
    _inFlightMutations.putIfAbsent(
      scopeKey,
      () => <String, _PendingPresetMutation>{},
    )[mutation.mutationId] = mutation;
    if (mutation.action == _PendingPresetAction.create &&
        mutation.presetId.isNotEmpty) {
      _inFlightCreateCompleters
          .putIfAbsent(scopeKey, () => <String, Completer<String?>>{})
          .putIfAbsent(mutation.presetId, () => Completer<String?>());
    }
  }

  void _unmarkInFlight(
    String scopeKey,
    String mutationId, {
    String? createdServerId,
  }) {
    final map = _inFlightMutations[scopeKey];
    if (map == null) return;
    final removed = map.remove(mutationId);
    if (map.isEmpty) {
      _inFlightMutations.remove(scopeKey);
    }
    if (removed != null &&
        removed.action == _PendingPresetAction.create &&
        removed.presetId.isNotEmpty) {
      if (createdServerId != null &&
          createdServerId.isNotEmpty &&
          createdServerId != removed.presetId) {
        _remappedPresetIds.putIfAbsent(
          scopeKey,
          () => <String, String>{},
        )[removed.presetId] = createdServerId;
      }
      final completers = _inFlightCreateCompleters[scopeKey];
      final completer = completers?.remove(removed.presetId);
      if (completers != null && completers.isEmpty) {
        _inFlightCreateCompleters.remove(scopeKey);
      }
      if (completer != null && !completer.isCompleted) {
        completer.complete(createdServerId);
      }
    }
  }

  bool _hasInFlightSaveFor(String scopeKey, String presetId) {
    if (presetId.isEmpty) return false;
    final map = _inFlightMutations[scopeKey];
    if (map == null) return false;
    return map.values.any(
      (item) =>
          item.presetId == presetId &&
          item.action != _PendingPresetAction.delete,
    );
  }

  void _recordLatestOp(String scopeKey, String presetId, String opId) {
    if (presetId.isEmpty) return;
    _latestOpByPresetId.putIfAbsent(
      scopeKey,
      () => <String, String>{},
    )[presetId] = opId;
  }

  bool _isLatestOp(String scopeKey, String presetId, String opId) {
    if (presetId.isEmpty) return true;
    final latest = _latestOpByPresetId[scopeKey]?[presetId];
    return latest == null || latest == opId;
  }

  Future<T> _runQueueMutation<T>(
    String accountId,
    String trackId,
    Future<T> Function() action,
  ) {
    final key = _scopeKey(accountId, trackId);
    final previous = _queueLocks[key] ?? Future<void>.value();
    final completer = Completer<T>();
    final next = previous.then((_) async {
      try {
        final result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    _queueLocks[key] = next;
    next.whenComplete(() {
      if (identical(_queueLocks[key], next)) {
        _queueLocks.remove(key);
      }
    });
    return completer.future;
  }

  @override
  Future<Track> fetchTrack(String trackId) async {
    try {
      var response = await client.getRequest(
        '${HTTPConstants.tracks}/$trackId',
      );
      return Track.fromJson(response);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<RenderedTrack> renderTrack(
    String trackId,
    String partsRevision,
    List<String> partIds,
    List<int> pausesMs, {
    List<Map<String, String?>>? selectedParts,
  }) async {
    final body = <String, Object?>{
      'partsRevision': partsRevision,
      'partIds': partIds,
      'pausesMs': pausesMs,
      if (selectedParts != null)
        'selectedParts': [
          for (final item in selectedParts)
            {
              for (final entry in item.entries)
                if (entry.value != null) entry.key: entry.value,
            },
        ],
    };
    final response = await client.postRequestWithTimeout(
      '${HTTPConstants.tracks}/$trackId/render',
      body: body,
      timeout: const Duration(seconds: 240),
    );
    return (
      url: response['url'] as String,
      durationMs: response['durationMs'] as int,
      fileId: response['fileId'] as String,
    );
  }

  @override
  Future<List<TrackPreset>> listTrackPresets(String trackId) async {
    final initialPrefs = await _resolvePrefs();
    final accountId = _activeAccountId(initialPrefs);

    await _flushPendingMutations(trackId, accountId);

    try {
      final response = await client.getRequest(
        '${HTTPConstants.tracks}/$trackId/presets',
      );
      final rawList = response['results'] ?? response['presets'];
      final remotePresets = <TrackPreset>[
        if (rawList is List)
          for (final item in rawList)
            if (item is Map)
              TrackPreset.fromJson(item.cast<String, Object?>()),
      ];
      final currentPrefs = await _resolvePrefs();
      if (!_isSameAccount(accountId, currentPrefs)) {
        return remotePresets;
      }
      return await _runQueueMutation<List<TrackPreset>>(
        accountId,
        trackId,
        () async {
          final remainingPending = await _readPendingMutations(
            trackId,
            accountId,
          );
          final merged = _mergeRemoteWithPending(
            remotePresets,
            remainingPending,
          );
          await _writeLocalPresets(trackId, merged, accountId);
          return merged;
        },
      );
    } on UnauthorizedError {
      rethrow;
    } on ApiRejectedError {
      rethrow;
    } on AppError {
      return _readLocalPresets(trackId, accountId);
    }
  }

  @override
  Future<TrackPreset> saveTrackPreset(
    String trackId,
    TrackPreset preset,
  ) async {
    final initialPrefs = await _resolvePrefs();
    final accountId = _activeAccountId(initialPrefs);
    final scopeKey = _scopeKey(accountId, trackId);
    final opMutationId = _presetUuid.v4();

    // Si este preset local tiene un create en vuelo (directo o mediante un
    // flush pendiente), espera a que termine para obtener el UUID del servidor
    // y enviar un update con presetId en lugar de un segundo POST duplicado.
    var effectivePreset = preset;
    Future<void>? lastAwaited;
    while (effectivePreset.id.isNotEmpty) {
      final waitTarget = await _runQueueMutation<
        ({String? remappedId, Future<void>? waitFor})
      >(accountId, trackId, () async {
        final remappedId = _remappedPresetIds[scopeKey]?[effectivePreset.id];
        if (remappedId != null && remappedId.isNotEmpty) {
          return (remappedId: remappedId, waitFor: null);
        }
        final inFlightCreate =
            _inFlightCreateCompleters[scopeKey]?[effectivePreset.id];
        if (inFlightCreate != null) {
          return (remappedId: null, waitFor: inFlightCreate.future);
        }
        final inFlightFlush = _inFlightFlushes[scopeKey];
        if (inFlightFlush != null) {
          final pending = await _readPendingMutations(trackId, accountId);
          final hasPendingCreate = pending.any(
            (item) =>
                item.presetId == effectivePreset.id &&
                item.action == _PendingPresetAction.create,
          );
          if (hasPendingCreate) {
            return (remappedId: null, waitFor: inFlightFlush);
          }
        }
        return (remappedId: null, waitFor: null);
      });

      if (waitTarget.remappedId != null &&
          waitTarget.remappedId != effectivePreset.id) {
        effectivePreset = effectivePreset.copyWith(id: waitTarget.remappedId!);
        lastAwaited = null;
        continue;
      }
      if (waitTarget.waitFor != null &&
          !identical(waitTarget.waitFor, lastAwaited)) {
        lastAwaited = waitTarget.waitFor;
        try {
          await waitTarget.waitFor;
        } catch (_) {
          // Si falló el create/flush en vuelo, re-evalúa estado y continúa.
        }
        continue;
      }
      break;
    }

    final prep = await _runQueueMutation<
      ({
        bool wasPendingCreate,
        bool includePresetId,
        Set<String> supersededMutationIds,
      })
    >(accountId, trackId, () async {
      final pending = await _readPendingMutations(trackId, accountId);
      final supersededMutationIds = effectivePreset.id.isEmpty
          ? <String>{}
          : <String>{
              for (final item in pending)
                if (item.presetId == effectivePreset.id) item.mutationId,
            };
      final wasPendingCreate =
          effectivePreset.id.isNotEmpty &&
          pending.any(
            (item) =>
                item.presetId == effectivePreset.id &&
                item.action == _PendingPresetAction.create,
          );
      final includePresetId =
          effectivePreset.id.isNotEmpty &&
          !wasPendingCreate &&
          _presetUuidPattern.hasMatch(effectivePreset.id);

      if (effectivePreset.id.isNotEmpty) {
        _deletedInFlightIds[scopeKey]?.remove(effectivePreset.id);
        _recordLatestOp(scopeKey, effectivePreset.id, opMutationId);
      }
      _markInFlight(
        scopeKey,
        _PendingPresetMutation(
          mutationId: opMutationId,
          action: includePresetId
              ? _PendingPresetAction.update
              : _PendingPresetAction.create,
          presetId: effectivePreset.id,
          preset: effectivePreset,
        ),
      );
      return (
        wasPendingCreate: wasPendingCreate,
        includePresetId: includePresetId,
        supersededMutationIds: supersededMutationIds,
      );
    });

    try {
      final saved = await _postPresetToServer(
        trackId,
        effectivePreset,
        includePresetId: prep.includePresetId,
      );
      final currentPrefs = await _resolvePrefs();
      final pendingDeleteToExecute =
          await _runQueueMutation<_PendingPresetMutation?>(
            accountId,
            trackId,
            () async {
              _unmarkInFlight(
                scopeKey,
                opMutationId,
                createdServerId: prep.includePresetId ? null : saved.id,
              );
              if (!_isSameAccount(accountId, currentPrefs)) return null;

              final latest = await _readPendingMutations(trackId, accountId);
              final remaining = <_PendingPresetMutation>[];
              _PendingPresetMutation? remappedDelete;
              var hasNewerPendingEdit = false;

              final wasDeletedTombstone =
                  (effectivePreset.id.isNotEmpty &&
                      (_deletedInFlightIds[scopeKey]?.remove(
                            effectivePreset.id,
                          ) ??
                          false)) ||
                  (_deletedInFlightIds[scopeKey]?.remove(saved.id) ?? false);

              for (final item in latest) {
                if (prep.supersededMutationIds.contains(item.mutationId)) {
                  continue;
                }
                final matchesThisPreset =
                    (effectivePreset.id.isNotEmpty &&
                        item.presetId == effectivePreset.id) ||
                    item.presetId == saved.id;
                if (matchesThisPreset) {
                  if (item.action == _PendingPresetAction.delete) {
                    remappedDelete = item.copyWith(presetId: saved.id);
                    remaining.add(remappedDelete);
                    continue;
                  }
                  hasNewerPendingEdit = true;
                  if (effectivePreset.id.isNotEmpty &&
                      saved.id != effectivePreset.id) {
                    final remappedAction =
                        item.action == _PendingPresetAction.create
                        ? _PendingPresetAction.update
                        : item.action;
                    remaining.add(
                      item.copyWith(
                        action: remappedAction,
                        presetId: saved.id,
                        preset: item.preset?.copyWith(id: saved.id),
                      ),
                    );
                    continue;
                  }
                }
                remaining.add(item);
              }

              if (wasDeletedTombstone || remappedDelete != null) {
                if (remappedDelete == null) {
                  remappedDelete = _PendingPresetMutation(
                    mutationId: _presetUuid.v4(),
                    action: _PendingPresetAction.delete,
                    presetId: saved.id,
                  );
                  remaining.add(remappedDelete);
                }
                await _writePendingMutations(trackId, accountId, remaining);
                if (effectivePreset.id.isNotEmpty) {
                  await _removeLocalPreset(
                    trackId,
                    effectivePreset.id,
                    accountId,
                  );
                }
                await _removeLocalPreset(trackId, saved.id, accountId);
                return remappedDelete;
              }

              await _writePendingMutations(trackId, accountId, remaining);

              final hasNewerOp =
                  effectivePreset.id.isNotEmpty &&
                  !_isLatestOp(scopeKey, effectivePreset.id, opMutationId);
              final hasNewerLocalEdit = hasNewerPendingEdit || hasNewerOp;

              if (hasNewerLocalEdit) {
                if (effectivePreset.id.isNotEmpty &&
                    saved.id != effectivePreset.id) {
                  await _remapLocalPresetId(
                    trackId,
                    accountId,
                    fromId: effectivePreset.id,
                    toId: saved.id,
                  );
                }
                return null;
              }

              if (saved.id != effectivePreset.id &&
                  effectivePreset.id.isNotEmpty) {
                await _removeLocalPreset(
                  trackId,
                  effectivePreset.id,
                  accountId,
                );
              }
              await _upsertLocalPreset(trackId, saved, accountId);
              return null;
            },
          );

      if (pendingDeleteToExecute != null) {
        await _executeRemappedDelete(
          trackId,
          accountId,
          pendingDeleteToExecute,
        );
      }
      return saved;
    } on ApiRejectedError {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, opMutationId);
      });
      rethrow;
    } on UnauthorizedError {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, opMutationId);
      });
      rethrow;
    } on AppError {
      // Sin conexión o sin servicio: respalda localmente con UUIDv4 y encola la mutación.
      final hasValidUuid =
          effectivePreset.id.isNotEmpty &&
          _presetUuidPattern.hasMatch(effectivePreset.id);
      final localId = hasValidUuid ? effectivePreset.id : _presetUuid.v4();
      final localPreset = effectivePreset.id == localId
          ? effectivePreset
          : effectivePreset.copyWith(id: localId);
      final action = (!hasValidUuid || prep.wasPendingCreate)
          ? _PendingPresetAction.create
          : _PendingPresetAction.update;

      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, opMutationId);
        final wasDeleted =
            effectivePreset.id.isNotEmpty &&
            (_deletedInFlightIds[scopeKey]?.remove(effectivePreset.id) ??
                false);
        final supersededByNewerOp =
            effectivePreset.id.isNotEmpty &&
            !_isLatestOp(scopeKey, effectivePreset.id, opMutationId);
        if (wasDeleted || supersededByNewerOp) {
          return;
        }
        _recordLatestOp(scopeKey, localPreset.id, opMutationId);
        final existing = await _readPendingMutations(trackId, accountId);
        final updated = <_PendingPresetMutation>[];
        for (final item in existing) {
          if (prep.supersededMutationIds.contains(item.mutationId) ||
              item.presetId == localPreset.id ||
              (effectivePreset.id.isNotEmpty &&
                  item.presetId == effectivePreset.id)) {
            continue;
          }
          if (localPreset.isLastUsed && item.preset?.isLastUsed == true) {
            updated.add(
              item.copyWith(preset: item.preset!.copyWith(isLastUsed: false)),
            );
          } else {
            updated.add(item);
          }
        }
        updated.add(
          _PendingPresetMutation(
            mutationId: opMutationId,
            action: action,
            presetId: localPreset.id,
            preset: localPreset,
          ),
        );
        await _writePendingMutations(trackId, accountId, updated);
        if (effectivePreset.id.isNotEmpty &&
            effectivePreset.id != localPreset.id) {
          await _removeLocalPreset(trackId, effectivePreset.id, accountId);
        }
        await _upsertLocalPreset(trackId, localPreset, accountId);
      });
      return localPreset;
    } catch (_) {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, opMutationId);
      });
      rethrow;
    }
  }

  @override
  Future<void> deleteTrackPreset(String trackId, String presetId) async {
    final initialPrefs = await _resolvePrefs();
    final accountId = _activeAccountId(initialPrefs);
    final scopeKey = _scopeKey(accountId, trackId);
    final deleteMutationId = _presetUuid.v4();

    final plan = await _runQueueMutation<
      ({bool callServerDelete, Set<String> supersededMutationIds})
    >(accountId, trackId, () async {
      await _removeLocalPreset(trackId, presetId, accountId);
      _recordLatestOp(scopeKey, presetId, deleteMutationId);

      final pending = await _readPendingMutations(trackId, accountId);
      final hasInFlightSave = _hasInFlightSaveFor(scopeKey, presetId);
      final hasPendingCreate = pending.any(
        (item) =>
            item.presetId == presetId &&
            item.action == _PendingPresetAction.create,
      );

      if (hasInFlightSave) {
        // Una creación o actualización para este preset está en vuelo: registra
        // un tombstone y conserva el DELETE pendiente para aplicarlo en cuanto
        // el servidor devuelva el UUID real, sin re-agregar el preset localmente.
        _deletedInFlightIds
            .putIfAbsent(scopeKey, () => <String>{})
            .add(presetId);
        final updated = <_PendingPresetMutation>[
          for (final item in pending)
            if (item.presetId != presetId) item,
          _PendingPresetMutation(
            mutationId: deleteMutationId,
            action: _PendingPresetAction.delete,
            presetId: presetId,
          ),
        ];
        await _writePendingMutations(trackId, accountId, updated);
        return (callServerDelete: false, supersededMutationIds: <String>{});
      }

      if (hasPendingCreate) {
        final remaining = [
          for (final item in pending)
            if (item.presetId != presetId) item,
        ];
        if (remaining.length != pending.length) {
          await _writePendingMutations(trackId, accountId, remaining);
        }
        return (callServerDelete: false, supersededMutationIds: <String>{});
      }

      final supersededMutationIds = <String>{
        for (final item in pending)
          if (item.presetId == presetId) item.mutationId,
      };
      _markInFlight(
        scopeKey,
        _PendingPresetMutation(
          mutationId: deleteMutationId,
          action: _PendingPresetAction.delete,
          presetId: presetId,
        ),
      );
      return (
        callServerDelete: true,
        supersededMutationIds: supersededMutationIds,
      );
    });

    if (!plan.callServerDelete) {
      return;
    }

    try {
      await client.deleteRequest(
        '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(presetId)}',
      );
      final currentPrefs = await _resolvePrefs();
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutationId);
        if (_isSameAccount(accountId, currentPrefs) &&
            plan.supersededMutationIds.isNotEmpty) {
          await _removePendingMutationsByIdsLocked(
            trackId,
            accountId,
            plan.supersededMutationIds,
          );
        }
      });
    } on ApiRejectedError {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutationId);
      });
      rethrow;
    } on UnauthorizedError {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutationId);
      });
      rethrow;
    } on AppError {
      // Mantiene la eliminación pendiente para aplicarla al recuperar conexión.
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutationId);
        if (!_isLatestOp(scopeKey, presetId, deleteMutationId)) return;
        final existing = await _readPendingMutations(trackId, accountId);
        final updated = <_PendingPresetMutation>[
          for (final item in existing)
            if (!plan.supersededMutationIds.contains(item.mutationId) &&
                item.presetId != presetId)
              item,
          _PendingPresetMutation(
            mutationId: deleteMutationId,
            action: _PendingPresetAction.delete,
            presetId: presetId,
          ),
        ];
        await _writePendingMutations(trackId, accountId, updated);
      });
    } catch (_) {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutationId);
      });
      rethrow;
    }
  }

  Map<String, Object?> _buildSavePresetBody(
    TrackPreset preset, {
    required bool includePresetId,
  }) => <String, Object?>{
    if (includePresetId &&
        preset.id.isNotEmpty &&
        _presetUuidPattern.hasMatch(preset.id))
      'presetId': preset.id,
    'name': preset.name,
    'isLastUsed': preset.isLastUsed,
    'config': preset.toServerConfigJson(),
    'selectedParts': [for (final part in preset.selectedParts) part.toJson()],
    'pausesMs': preset.pausesMs,
  };

  Future<TrackPreset> _postPresetToServer(
    String trackId,
    TrackPreset preset, {
    required bool includePresetId,
  }) async {
    final response = await client.postRequest(
      '${HTTPConstants.tracks}/$trackId/presets',
      body: _buildSavePresetBody(preset, includePresetId: includePresetId),
    );
    final rawPreset = response['preset'] is Map
        ? (response['preset'] as Map).cast<String, Object?>()
        : response.cast<String, Object?>();
    if (rawPreset['id'] != null) {
      return TrackPreset.fromJson(rawPreset);
    }
    final fallbackId =
        preset.id.isNotEmpty && _presetUuidPattern.hasMatch(preset.id)
        ? preset.id
        : _presetUuid.v4();
    return preset.copyWith(id: fallbackId);
  }

  Future<void> _flushPendingMutations(
    String trackId,
    String accountId,
  ) {
    final key = _scopeKey(accountId, trackId);
    final existing = _inFlightFlushes[key];
    if (existing != null) {
      return existing;
    }
    late final Future<void> run;
    run = _doFlushPendingMutations(trackId, accountId).whenComplete(() {
      if (identical(_inFlightFlushes[key], run)) {
        _inFlightFlushes.remove(key);
      }
    });
    _inFlightFlushes[key] = run;
    return run;
  }

  Future<void> _doFlushPendingMutations(
    String trackId,
    String accountId,
  ) async {
    final scopeKey = _scopeKey(accountId, trackId);
    final pending = await _runQueueMutation<List<_PendingPresetMutation>>(
      accountId,
      trackId,
      () => _readPendingMutations(trackId, accountId),
    );
    if (pending.isEmpty) return;

    for (final mutation in pending) {
      final currentPrefs = await _resolvePrefs();
      if (!_isSameAccount(accountId, currentPrefs)) return;

      final stillPending = await _runQueueMutation<bool>(
        accountId,
        trackId,
        () async {
          final latest = await _readPendingMutations(trackId, accountId);
          final exists = latest.any(
            (item) => item.mutationId == mutation.mutationId,
          );
          if (!exists) return false;
          _markInFlight(scopeKey, mutation);
          return true;
        },
      );
      if (!stillPending) continue;

      try {
        switch (mutation.action) {
          case _PendingPresetAction.create:
            final saved = await _postPresetToServer(
              trackId,
              mutation.preset!,
              includePresetId: false,
            );
            final pendingDelete = await _confirmPendingMutation(
              trackId,
              accountId,
              confirmed: mutation,
              saved: saved,
            );
            if (pendingDelete != null) {
              await _executeRemappedDelete(trackId, accountId, pendingDelete);
            }
          case _PendingPresetAction.update:
            TrackPreset saved;
            try {
              saved = await _postPresetToServer(
                trackId,
                mutation.preset!,
                includePresetId: true,
              );
            } on ApiRejectedError catch (error) {
              if (error.statusCode != 404) rethrow;
              saved = await _postPresetToServer(
                trackId,
                mutation.preset!,
                includePresetId: false,
              );
            }
            final pendingDelete = await _confirmPendingMutation(
              trackId,
              accountId,
              confirmed: mutation,
              saved: saved,
            );
            if (pendingDelete != null) {
              await _executeRemappedDelete(trackId, accountId, pendingDelete);
            }
          case _PendingPresetAction.delete:
            try {
              await client.deleteRequest(
                '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(mutation.presetId)}',
              );
            } on NotFoundError {
              // Ya no existe en el servidor.
            } on ApiRejectedError catch (error) {
              if (error.statusCode != 404) rethrow;
            }
            await _confirmPendingMutation(
              trackId,
              accountId,
              confirmed: mutation,
            );
        }
      } on UnauthorizedError {
        await _runQueueMutation<void>(accountId, trackId, () async {
          _unmarkInFlight(scopeKey, mutation.mutationId);
        });
        rethrow;
      } on ApiRejectedError {
        await _runQueueMutation<void>(accountId, trackId, () async {
          _unmarkInFlight(scopeKey, mutation.mutationId);
        });
        // Conserva otras mutaciones pendientes si el servidor rechazó esta entrada.
        continue;
      } on AppError {
        await _runQueueMutation<void>(accountId, trackId, () async {
          _unmarkInFlight(scopeKey, mutation.mutationId);
        });
        // Error transitorio o sin red: detiene el vaciado sin perder cambios pendientes.
        break;
      } catch (_) {
        await _runQueueMutation<void>(accountId, trackId, () async {
          _unmarkInFlight(scopeKey, mutation.mutationId);
        });
        rethrow;
      }
    }
  }

  Future<void> _executeRemappedDelete(
    String trackId,
    String accountId,
    _PendingPresetMutation deleteMutation,
  ) async {
    final scopeKey = _scopeKey(accountId, trackId);
    await _runQueueMutation<void>(accountId, trackId, () async {
      _markInFlight(scopeKey, deleteMutation);
    });
    try {
      try {
        await client.deleteRequest(
          '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(deleteMutation.presetId)}',
        );
      } on NotFoundError {
        // Ya no existe en el servidor.
      } on ApiRejectedError catch (error) {
        if (error.statusCode != 404) rethrow;
      }
      await _confirmPendingMutation(
        trackId,
        accountId,
        confirmed: deleteMutation,
      );
    } on UnauthorizedError {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutation.mutationId);
      });
      rethrow;
    } on AppError {
      // Mantiene el DELETE remapeado en cola para el siguiente intento en línea.
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutation.mutationId);
      });
    } catch (_) {
      await _runQueueMutation<void>(accountId, trackId, () async {
        _unmarkInFlight(scopeKey, deleteMutation.mutationId);
      });
      rethrow;
    }
  }

  /// Re-reads the CURRENT persisted queue under [_queueLocks] and removes ONLY
  /// [confirmed] by its unique [mutationId], preserving every concurrent edit
  /// or delete added while the network request was in flight.
  ///
  /// If a local preset was deleted while its create/update was in flight, this
  /// NEVER re-adds [saved] locally; instead it remaps the pending delete to
  /// [saved.id] and returns it so the caller can immediately issue `DELETE`.
  Future<_PendingPresetMutation?> _confirmPendingMutation(
    String trackId,
    String accountId, {
    required _PendingPresetMutation confirmed,
    TrackPreset? saved,
  }) {
    final scopeKey = _scopeKey(accountId, trackId);
    return _runQueueMutation<_PendingPresetMutation?>(accountId, trackId, () async {
      _unmarkInFlight(
        scopeKey,
        confirmed.mutationId,
        createdServerId: confirmed.action == _PendingPresetAction.create
            ? saved?.id
            : null,
      );

      final latest = await _readPendingMutations(trackId, accountId);
      final remaining = <_PendingPresetMutation>[];
      var hasNewerLocalEdit = false;
      _PendingPresetMutation? remappedDelete;

      final wasDeletedTombstone =
          (_deletedInFlightIds[scopeKey]?.remove(confirmed.presetId) ??
              false) ||
          (saved != null &&
              (_deletedInFlightIds[scopeKey]?.remove(saved.id) ?? false));

      for (final item in latest) {
        if (item.mutationId == confirmed.mutationId) {
          continue;
        }
        final matchesThisPreset =
            item.presetId == confirmed.presetId ||
            (saved != null && item.presetId == saved.id);
        if (matchesThisPreset) {
          if (saved != null && item.action == _PendingPresetAction.delete) {
            remappedDelete = item.copyWith(presetId: saved.id);
            remaining.add(remappedDelete);
            continue;
          }
          hasNewerLocalEdit = true;
          if (saved != null && saved.id != confirmed.presetId) {
            final remappedAction = item.action == _PendingPresetAction.create
                ? _PendingPresetAction.update
                : item.action;
            remaining.add(
              item.copyWith(
                action: remappedAction,
                presetId: saved.id,
                preset: item.preset?.copyWith(id: saved.id),
              ),
            );
            continue;
          }
        }
        remaining.add(item);
      }

      if (saved != null && (wasDeletedTombstone || remappedDelete != null)) {
        if (remappedDelete == null) {
          remappedDelete = _PendingPresetMutation(
            mutationId: _presetUuid.v4(),
            action: _PendingPresetAction.delete,
            presetId: saved.id,
          );
          remaining.add(remappedDelete);
        }
        await _writePendingMutations(trackId, accountId, remaining);
        await _removeLocalPreset(trackId, confirmed.presetId, accountId);
        await _removeLocalPreset(trackId, saved.id, accountId);
        return remappedDelete;
      }

      await _writePendingMutations(trackId, accountId, remaining);

      if (saved != null) {
        final hasNewerOp = !_isLatestOp(
          scopeKey,
          confirmed.presetId,
          confirmed.mutationId,
        );
        if (hasNewerLocalEdit || hasNewerOp) {
          if (saved.id != confirmed.presetId) {
            await _remapLocalPresetId(
              trackId,
              accountId,
              fromId: confirmed.presetId,
              toId: saved.id,
            );
          }
        } else {
          if (saved.id != confirmed.presetId) {
            await _removeLocalPreset(trackId, confirmed.presetId, accountId);
          }
          await _upsertLocalPreset(trackId, saved, accountId);
        }
      }
      return null;
    });
  }

  Future<void> _remapLocalPresetId(
    String trackId,
    String accountId, {
    required String fromId,
    required String toId,
  }) async {
    if (fromId.isEmpty || toId.isEmpty || fromId == toId) return;
    final existing = await _readLocalPresets(trackId, accountId);
    var changed = false;
    final remapped = <TrackPreset>[];
    for (final item in existing) {
      if (item.id == fromId) {
        remapped.add(item.copyWith(id: toId));
        changed = true;
      } else if (item.id != toId) {
        remapped.add(item);
      }
    }
    if (changed) {
      await _writeLocalPresets(trackId, remapped, accountId);
    }
  }

  Future<void> _removePendingMutationsByIdsLocked(
    String trackId,
    String accountId,
    Set<String> mutationIds,
  ) async {
    if (mutationIds.isEmpty) return;
    final existing = await _readPendingMutations(trackId, accountId);
    final remaining = [
      for (final item in existing)
        if (!mutationIds.contains(item.mutationId)) item,
    ];
    if (remaining.length != existing.length) {
      await _writePendingMutations(trackId, accountId, remaining);
    }
  }

  List<TrackPreset> _mergeRemoteWithPending(
    List<TrackPreset> remote,
    List<_PendingPresetMutation> pending,
  ) {
    if (pending.isEmpty) return remote;
    var merged = List<TrackPreset>.of(remote);
    for (final mutation in pending) {
      switch (mutation.action) {
        case _PendingPresetAction.delete:
          merged = [
            for (final item in merged)
              if (item.id != mutation.presetId) item,
          ];
        case _PendingPresetAction.create:
        case _PendingPresetAction.update:
          final preset = mutation.preset;
          if (preset == null) continue;
          merged = [
            for (final item in merged)
              if (item.id != preset.id)
                preset.isLastUsed && item.isLastUsed
                    ? item.copyWith(isLastUsed: false)
                    : item,
            preset,
          ];
      }
    }
    return merged;
  }

  String _activeAccountId(SharedPreferences? prefs) {
    try {
      final meId = ref.read(meProvider).value?.id;
      if (meId != null && meId.isNotEmpty) return meId;
    } catch (_) {
      // meProvider puede no estar disponible en pruebas unitarias aisladas.
    }
    final serverId = prefs?.getString(SharedPreferenceConstants.serverUserId);
    if (serverId != null && serverId.isNotEmpty) return serverId;
    final localId = prefs?.getString(SharedPreferenceConstants.userId);
    if (localId != null && localId.isNotEmpty) return localId;
    return 'anon';
  }

  bool _isSameAccount(String expectedAccountId, SharedPreferences? prefs) =>
      _activeAccountId(prefs) == expectedAccountId;

  String _presetsCacheKey(String trackId, String accountId) =>
      '$_localTrackPresetsPrefix${accountId}_$trackId';

  String _pendingMutationsKey(String trackId, String accountId) =>
      '$_pendingTrackPresetsPrefix${accountId}_$trackId';

  Future<SharedPreferences?> _resolvePrefs() async {
    SharedPreferences? fromRef;
    try {
      fromRef = ref.read(sharedPreferencesProvider);
    } catch (_) {
      fromRef = null;
    }
    if (fromRef != null) return fromRef;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<List<TrackPreset>> _readLocalPresets(
    String trackId,
    String accountId,
  ) async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_presetsCacheKey(trackId, accountId));
    if (raw == null || raw.isEmpty) return const <TrackPreset>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <TrackPreset>[];
      return [
        for (final item in decoded)
          if (item is Map) TrackPreset.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return const <TrackPreset>[];
    }
  }

  Future<void> _writeLocalPresets(
    String trackId,
    List<TrackPreset> presets,
    String accountId,
  ) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    await prefs.setString(
      _presetsCacheKey(trackId, accountId),
      jsonEncode([for (final preset in presets) preset.toJson()]),
    );
  }

  Future<void> _upsertLocalPreset(
    String trackId,
    TrackPreset preset,
    String accountId,
  ) async {
    final existing = await _readLocalPresets(trackId, accountId);
    final updated = <TrackPreset>[
      for (final item in existing)
        if (item.id != preset.id)
          preset.isLastUsed && item.isLastUsed
              ? item.copyWith(isLastUsed: false)
              : item,
      preset,
    ];
    await _writeLocalPresets(trackId, updated, accountId);
  }

  Future<void> _removeLocalPreset(
    String trackId,
    String presetId,
    String accountId,
  ) async {
    final existing = await _readLocalPresets(trackId, accountId);
    final remaining = [
      for (final item in existing)
        if (item.id != presetId) item,
    ];
    await _writeLocalPresets(trackId, remaining, accountId);
  }

  Future<List<_PendingPresetMutation>> _readPendingMutations(
    String trackId,
    String accountId,
  ) async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_pendingMutationsKey(trackId, accountId));
    if (raw == null || raw.isEmpty) return const <_PendingPresetMutation>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <_PendingPresetMutation>[];
      return [
        for (final item in decoded)
          if (item is Map)
            ?_PendingPresetMutation.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return const <_PendingPresetMutation>[];
    }
  }

  Future<void> _writePendingMutations(
    String trackId,
    String accountId,
    List<_PendingPresetMutation> mutations,
  ) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    final key = _pendingMutationsKey(trackId, accountId);
    if (mutations.isEmpty) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(
      key,
      jsonEncode([for (final mutation in mutations) mutation.toJson()]),
    );
  }

  @override
  Future<List<Track>> fetchTrackFromPreference() async {
    var downloadedTrackList = <Track>[];
    var downloadedTrackFromPref = ref
        .read(sharedPreferencesProvider)
        .getString(SharedPreferenceConstants.downloads);
    if (downloadedTrackFromPref != null) {
      var tempList = [];
      tempList = json.decode(downloadedTrackFromPref);
      for (var element in tempList) {
        downloadedTrackList.add(Track.fromJson(element));
      }
    }

    return downloadedTrackList;
  }

  @override
  Future<void> addTrackInPreference(List<Track> trackList) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(SharedPreferenceConstants.downloads, json.encode(trackList));
  }

  @override
  Future<void> addCurrentlyPlayingTrackInPreference(Track track) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          SharedPreferenceConstants.currentPlayingTrack,
          json.encode(track),
        );
  }

  @override
  Future<void> removeCurrentlyPlayingTrackInPreference() async {
    await ref
        .read(sharedPreferencesProvider)
        .remove(SharedPreferenceConstants.currentPlayingTrack);
  }

  @override
  Future<Track?> fetchCurrentlyPlayingTrackFromPreference() async {
    var track = ref
        .read(sharedPreferencesProvider)
        .getString(SharedPreferenceConstants.currentPlayingTrack);
    if (track != null) {
      return Track.fromJson(json.decode(track));
    }

    return null;
  }
}

@riverpod
TrackRepository trackRepository(Ref ref) {
  return TrackRepositoryImpl(
    ref: ref,
    client: ref.watch(httpApiServiceProvider),
  );
}
