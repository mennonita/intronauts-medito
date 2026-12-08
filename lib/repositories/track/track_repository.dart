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

part 'track_repository.g.dart';

typedef RenderedTrack = ({String url, int durationMs, String fileId});

const _localTrackPresetsPrefix = 'track_modular_presets_';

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

  TrackRepositoryImpl({required this.ref, required this.client});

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
    try {
      final response = await client.getRequest(
        '${HTTPConstants.tracks}/$trackId/presets',
      );
      final rawList = response['results'] ?? response['presets'];
      final presets = <TrackPreset>[
        if (rawList is List)
          for (final item in rawList)
            if (item is Map)
              TrackPreset.fromJson(item.cast<String, Object?>()),
      ];
      await _writeLocalPresets(trackId, presets);
      return presets;
    } on UnauthorizedError {
      rethrow;
    } on ApiRejectedError {
      rethrow;
    } on AppError {
      return _readLocalPresets(trackId);
    }
  }

  @override
  Future<TrackPreset> saveTrackPreset(
    String trackId,
    TrackPreset preset,
  ) async {
    final body = <String, Object?>{
      if (preset.id.isNotEmpty) 'presetId': preset.id,
      'name': preset.name,
      'isLastUsed': preset.isLastUsed,
      'config': preset.toServerConfigJson(),
      'selectedParts': [for (final part in preset.selectedParts) part.toJson()],
      'pausesMs': preset.pausesMs,
    };
    try {
      final response = await client.postRequest(
        '${HTTPConstants.tracks}/$trackId/presets',
        body: body,
      );
      final rawPreset = response['preset'] is Map
          ? (response['preset'] as Map).cast<String, Object?>()
          : response.cast<String, Object?>();
      final saved = rawPreset['id'] != null
          ? TrackPreset.fromJson(rawPreset)
          : preset.copyWith(
              id: preset.id.isNotEmpty
                  ? preset.id
                  : 'local-${DateTime.now().microsecondsSinceEpoch}',
            );
      await _upsertLocalPreset(trackId, saved);
      return saved;
    } on ApiRejectedError {
      rethrow;
    } on UnauthorizedError {
      rethrow;
    } on AppError {
      // Sin conexión o sin servicio: respalda localmente en el dispositivo.
      final localPreset = preset.id.isNotEmpty
          ? preset
          : preset.copyWith(
              id: 'local-${DateTime.now().microsecondsSinceEpoch}',
            );
      await _upsertLocalPreset(trackId, localPreset);
      return localPreset;
    }
  }

  @override
  Future<void> deleteTrackPreset(String trackId, String presetId) async {
    await _removeLocalPreset(trackId, presetId);
    try {
      await client.deleteRequest(
        '${HTTPConstants.tracks}/$trackId/presets/${Uri.encodeComponent(presetId)}',
      );
    } on ApiRejectedError {
      rethrow;
    } on UnauthorizedError {
      rethrow;
    } on AppError {
      // Mantiene la eliminación local si no hay conexión disponible.
    }
  }

  String _presetsCacheKey(String trackId, SharedPreferences? prefs) {
    final account = prefs?.getString(SharedPreferenceConstants.serverUserId) ??
        prefs?.getString(SharedPreferenceConstants.userId) ??
        'anon';
    return '$_localTrackPresetsPrefix${account}_$trackId';
  }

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

  Future<List<TrackPreset>> _readLocalPresets(String trackId) async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_presetsCacheKey(trackId, prefs));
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
  ) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    await prefs.setString(
      _presetsCacheKey(trackId, prefs),
      jsonEncode([for (final preset in presets) preset.toJson()]),
    );
  }

  Future<void> _upsertLocalPreset(String trackId, TrackPreset preset) async {
    final existing = await _readLocalPresets(trackId);
    final updated = <TrackPreset>[
      for (final item in existing)
        if (item.id != preset.id)
          preset.isLastUsed && item.isLastUsed
              ? item.copyWith(isLastUsed: false)
              : item,
      preset,
    ];
    await _writeLocalPresets(trackId, updated);
  }

  Future<void> _removeLocalPreset(String trackId, String presetId) async {
    final existing = await _readLocalPresets(trackId);
    final remaining = [
      for (final item in existing)
        if (item.id != presetId) item,
    ];
    await _writeLocalPresets(trackId, remaining);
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
