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

  TrackRepositoryImpl({required this.ref, required this.client});

  String _scopeKey(String accountId, String trackId) =>
      '$accountId\u0000$trackId';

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
      final remainingPending = await _readPendingMutations(trackId, accountId);
      final merged = _mergeRemoteWithPending(remotePresets, remainingPending);
      await _writeLocalPresets(trackId, merged, accountId);
      return merged;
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
    final pending = await _readPendingMutations(trackId, accountId);
    final wasPendingCreate =
        preset.id.isNotEmpty &&
        pending.any(
          (item) =>
              item.presetId == preset.id &&
              item.action == _PendingPresetAction.create,
        );
    final includePresetId =
        preset.id.isNotEmpty &&
        !wasPendingCreate &&
        _presetUuidPattern.hasMatch(preset.id);

    try {
      final saved = await _postPresetToServer(
        trackId,
        preset,
        includePresetId: includePresetId,
      );
      final currentPrefs = await _resolvePrefs();
      if (_isSameAccount(accountId, currentPrefs)) {
        await _removePendingMutation(trackId, accountId, preset.id);
        if (saved.id != preset.id) {
          await _removePendingMutation(trackId, accountId, saved.id);
          if (preset.id.isNotEmpty) {
            await _removeLocalPreset(trackId, preset.id, accountId);
          }
        }
        await _upsertLocalPreset(trackId, saved, accountId);
      }
      return saved;
    } on ApiRejectedError {
      rethrow;
    } on UnauthorizedError {
      rethrow;
    } on AppError {
      // Sin conexión o sin servicio: respalda localmente con UUIDv4 y encola la mutación.
      final hasValidUuid =
          preset.id.isNotEmpty && _presetUuidPattern.hasMatch(preset.id);
      final localId = hasValidUuid ? preset.id : _presetUuid.v4();
      final localPreset = preset.id == localId
          ? preset
          : preset.copyWith(id: localId);
      final action = (!hasValidUuid || wasPendingCreate)
          ? _PendingPresetAction.create
          : _PendingPresetAction.update;
      await _enqueuePendingMutation(
        trackId,
        accountId,
        _PendingPresetMutation(
          mutationId: _presetUuid.v4(),
          action: action,
          presetId: localPreset.id,
          preset: localPreset,
        ),
        previousPresetId: preset.id.isNotEmpty && preset.id != localPreset.id
            ? preset.id
            : null,
      );
      if (preset.id.isNotEmpty && preset.id != localPreset.id) {
        await _removeLocalPreset(trackId, preset.id, accountId);
      }
      await _upsertLocalPreset(trackId, localPreset, accountId);
      return localPreset;
    }
  }

  @override
  Future<void> deleteTrackPreset(String trackId, String presetId) async {
    final initialPrefs = await _resolvePrefs();
    final accountId = _activeAccountId(initialPrefs);
    await _removeLocalPreset(trackId, presetId, accountId);

    final pending = await _readPendingMutations(trackId, accountId);
    final wasPendingCreate = pending.any(
      (item) =>
          item.presetId == presetId &&
          item.action == _PendingPresetAction.create,
    );
    if (wasPendingCreate) {
      await _removePendingMutation(trackId, accountId, presetId);
      return;
    }

    try {
      await client.deleteRequest(
        '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(presetId)}',
      );
      final currentPrefs = await _resolvePrefs();
      if (_isSameAccount(accountId, currentPrefs)) {
        await _removePendingMutation(trackId, accountId, presetId);
      }
    } on ApiRejectedError {
      rethrow;
    } on UnauthorizedError {
      rethrow;
    } on AppError {
      // Mantiene la eliminación pendiente para aplicarla al recuperar conexión.
      await _enqueuePendingMutation(
        trackId,
        accountId,
        _PendingPresetMutation(
          mutationId: _presetUuid.v4(),
          action: _PendingPresetAction.delete,
          presetId: presetId,
        ),
      );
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
    final pending = await _readPendingMutations(trackId, accountId);
    if (pending.isEmpty) return;

    for (final mutation in pending) {
      final currentPrefs = await _resolvePrefs();
      if (!_isSameAccount(accountId, currentPrefs)) return;

      try {
        switch (mutation.action) {
          case _PendingPresetAction.create:
            final saved = await _postPresetToServer(
              trackId,
              mutation.preset!,
              includePresetId: false,
            );
            final hasNewerLocalEdit = await _confirmPendingMutation(
              trackId,
              accountId,
              confirmed: mutation,
              saved: saved,
            );
            if (!hasNewerLocalEdit) {
              if (saved.id != mutation.presetId) {
                await _removeLocalPreset(trackId, mutation.presetId, accountId);
              }
              await _upsertLocalPreset(trackId, saved, accountId);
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
            final hasNewerLocalEdit = await _confirmPendingMutation(
              trackId,
              accountId,
              confirmed: mutation,
              saved: saved,
            );
            if (!hasNewerLocalEdit) {
              if (saved.id != mutation.presetId) {
                await _removeLocalPreset(trackId, mutation.presetId, accountId);
              }
              await _upsertLocalPreset(trackId, saved, accountId);
            }
          case _PendingPresetAction.delete:
            try {
              await client.deleteRequest(
                '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(mutation.presetId)}',
              );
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
        rethrow;
      } on ApiRejectedError {
        // Conserva otras mutaciones pendientes si el servidor rechazó esta entrada.
        continue;
      } on AppError {
        // Error transitorio o sin red: detiene el vaciado sin perder cambios pendientes.
        break;
      }
    }
  }

  /// Re-reads the CURRENT persisted queue and removes ONLY [confirmed] by its
  /// unique [mutationId], preserving every concurrent offline edit added while
  /// the network request was in flight. Returns `true` if a newer pending
  /// mutation for the same preset replaced [confirmed] mid-flush.
  Future<bool> _confirmPendingMutation(
    String trackId,
    String accountId, {
    required _PendingPresetMutation confirmed,
    TrackPreset? saved,
  }) {
    return _runQueueMutation<bool>(accountId, trackId, () async {
      final latest = await _readPendingMutations(trackId, accountId);
      final remaining = <_PendingPresetMutation>[];
      var hasNewerLocalEdit = false;

      for (final item in latest) {
        if (item.mutationId == confirmed.mutationId) {
          continue;
        }
        if (item.presetId == confirmed.presetId) {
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

      await _writePendingMutations(trackId, accountId, remaining);
      return hasNewerLocalEdit;
    });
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

  Future<void> _enqueuePendingMutation(
    String trackId,
    String accountId,
    _PendingPresetMutation mutation, {
    String? previousPresetId,
  }) {
    return _runQueueMutation<void>(accountId, trackId, () async {
      final existing = await _readPendingMutations(trackId, accountId);
      final updated = <_PendingPresetMutation>[];
      for (final item in existing) {
        if (item.presetId == mutation.presetId ||
            (previousPresetId != null && item.presetId == previousPresetId)) {
          continue;
        }
        if (mutation.preset?.isLastUsed == true &&
            item.preset?.isLastUsed == true) {
          updated.add(
            item.copyWith(preset: item.preset!.copyWith(isLastUsed: false)),
          );
        } else {
          updated.add(item);
        }
      }
      updated.add(mutation);
      await _writePendingMutations(trackId, accountId, updated);
    });
  }

  Future<void> _removePendingMutation(
    String trackId,
    String accountId,
    String presetId,
  ) {
    if (presetId.isEmpty) return Future<void>.value();
    return _runQueueMutation<void>(accountId, trackId, () async {
      final existing = await _readPendingMutations(trackId, accountId);
      final remaining = [
        for (final item in existing)
          if (item.presetId != presetId) item,
      ];
      if (remaining.length != existing.length) {
        await _writePendingMutations(trackId, accountId, remaining);
      }
    });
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
