import 'dart:convert';

import 'package:medito/config/brand.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrato de acceso HTTP y caché offline por cuenta/marca para `/medito/v1/dream-yoga/*`.
abstract class DreamYogaRepository {
  Future<DreamYogaConfig> fetchConfig();

  Future<DreamYogaUserSettings> fetchSettings();

  Future<DreamYogaUserSettings> updateSettings(
    UpdateDreamYogaUserSettingsInput input,
  );

  Future<DreamYogaEntriesPage> fetchEntries({
    String? cursor,
    int limit = 30,
    String? q,
    DreamLucidityLevel? lucidityLevel,
    DreamSignCategory? signCategory,
    String? from,
    String? to,
  });

  Future<DreamYogaEntry> createEntry(CreateDreamYogaEntryInput input);

  Future<DreamYogaEntry> updateEntry(
    String id,
    UpdateDreamYogaEntryInput input,
  );

  Future<void> deleteEntry(String id);

  Future<DreamYogaVerifyIdsResult> verifyEntryIds(List<String> ids);

  Future<DreamYogaProspectiveDay?> fetchProspectiveDay(String practiceDate);

  Future<DreamYogaProspectiveDay> ensureProspectiveDay(String practiceDate);

  Future<DreamYogaProspectiveDay> updateProspectiveTarget(
    String practiceDate,
    String targetId,
    DreamProspectiveTargetStatus status,
  );

  Future<DreamYogaProspectiveDay> replaceProspectiveDay(
    String practiceDate,
    ReplaceDreamProspectiveDayInput input,
  );

  Future<DreamYogaProspectiveDay> incrementDaytimeCheck(String practiceDate);

  Future<DreamYogaNightSession?> fetchNightSession(String practiceDate);

  Future<DreamYogaNightSession> upsertNightSession(
    String practiceDate,
    UpsertDreamYogaNightSessionInput input,
  );

  Future<DreamYogaPatternsSummary> fetchPatterns({int days = 30, String? today});

  DreamYogaConfig? readCachedConfig({
    required String accountId,
    String? brandKey,
  });

  Future<void> writeCachedConfig(
    DreamYogaConfig config, {
    required String accountId,
    String? brandKey,
  });

  DreamYogaUserSettings? readCachedSettings({
    required String accountId,
    String? brandKey,
  });

  Future<void> writeCachedSettings(
    DreamYogaUserSettings settings, {
    required String accountId,
    String? brandKey,
  });

  Future<void> clearCache();
}

class DreamYogaRepositoryImpl implements DreamYogaRepository {
  DreamYogaRepositoryImpl({
    required this.client,
    this.prefs,
    String? brandKey,
  }) : _brandKey = brandKey ?? brandFileSlug();

  final HttpApiService client;
  final SharedPreferences? prefs;
  final String _brandKey;

  static String _seg(String value) => Uri.encodeComponent(value);

  @override
  Future<DreamYogaConfig> fetchConfig() async {
    final response = await client.getRequest(HTTPConstants.dreamYogaConfig);
    return DreamYogaConfig.fromJson(response);
  }

  @override
  Future<DreamYogaUserSettings> fetchSettings() async {
    final response = await client.getRequest(HTTPConstants.dreamYogaSettings);
    final raw = response['settings'] is Map
        ? Map<String, dynamic>.from(response['settings'] as Map)
        : response;
    return DreamYogaUserSettings.fromJson(raw);
  }

  @override
  Future<DreamYogaUserSettings> updateSettings(
    UpdateDreamYogaUserSettingsInput input,
  ) async {
    final response = await client.putRequest(
      HTTPConstants.dreamYogaSettings,
      body: input.toJson(),
    );
    final raw = response['settings'] is Map
        ? Map<String, dynamic>.from(response['settings'] as Map)
        : response;
    return DreamYogaUserSettings.fromJson(raw);
  }

  @override
  Future<DreamYogaEntriesPage> fetchEntries({
    String? cursor,
    int limit = 30,
    String? q,
    DreamLucidityLevel? lucidityLevel,
    DreamSignCategory? signCategory,
    String? from,
    String? to,
  }) async {
    final query = <String, dynamic>{
      'limit': '$limit',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (lucidityLevel != null) 'lucidityLevel': lucidityLevel.wire,
      if (signCategory != null) 'signCategory': signCategory.wire,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };
    final response = await client.getRequest(
      HTTPConstants.dreamYogaEntries,
      queryParams: query,
    );
    return DreamYogaEntriesPage.fromJson(response);
  }

  @override
  Future<DreamYogaEntry> createEntry(CreateDreamYogaEntryInput input) async {
    final response = await client.postRequest(
      HTTPConstants.dreamYogaEntries,
      body: input.toJson(),
    );
    final raw = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final entry = DreamYogaEntry.fromJson(raw);
    if (entry.id.isEmpty) throw const UnknownError();
    return entry;
  }

  @override
  Future<DreamYogaEntry> updateEntry(
    String id,
    UpdateDreamYogaEntryInput input,
  ) async {
    final response = await client.patchRequest(
      '${HTTPConstants.dreamYogaEntries}/${_seg(id)}',
      body: input.toJson(),
    );
    final raw = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final entry = DreamYogaEntry.fromJson(raw);
    if (entry.id.isEmpty) throw const UnknownError();
    return entry;
  }

  @override
  Future<void> deleteEntry(String id) async {
    await client.deleteRequest('${HTTPConstants.dreamYogaEntries}/${_seg(id)}');
  }

  @override
  Future<DreamYogaVerifyIdsResult> verifyEntryIds(List<String> ids) async {
    final response = await client.postRequest(
      HTTPConstants.dreamYogaEntriesVerifyIds,
      body: {'ids': ids},
    );
    return DreamYogaVerifyIdsResult.fromJson(response);
  }

  @override
  Future<DreamYogaProspectiveDay?> fetchProspectiveDay(
    String practiceDate,
  ) async {
    final response = await client.getRequest(
      '${HTTPConstants.dreamYogaProspectiveDays}/${_seg(practiceDate)}',
    );
    final rawDay = response['day'];
    if (rawDay == null) return null;
    if (rawDay is! Map) throw const UnknownError();
    return DreamYogaProspectiveDay.fromJson(Map<String, dynamic>.from(rawDay));
  }

  @override
  Future<DreamYogaProspectiveDay> ensureProspectiveDay(
    String practiceDate,
  ) async {
    final response = await client.postRequest(
      '${HTTPConstants.dreamYogaProspectiveDays}/${_seg(practiceDate)}/ensure',
      body: const <String, dynamic>{},
    );
    final rawDay = response['day'];
    if (rawDay is! Map) throw const UnknownError();
    return DreamYogaProspectiveDay.fromJson(Map<String, dynamic>.from(rawDay));
  }

  @override
  Future<DreamYogaProspectiveDay> updateProspectiveTarget(
    String practiceDate,
    String targetId,
    DreamProspectiveTargetStatus status,
  ) async {
    final response = await client.patchRequest(
      '${HTTPConstants.dreamYogaProspectiveDays}/${_seg(practiceDate)}/targets/${_seg(targetId)}',
      body: {'status': status.wire},
    );
    final rawDay = response['day'];
    if (rawDay is! Map) throw const UnknownError();
    return DreamYogaProspectiveDay.fromJson(Map<String, dynamic>.from(rawDay));
  }

  @override
  Future<DreamYogaProspectiveDay> replaceProspectiveDay(
    String practiceDate,
    ReplaceDreamProspectiveDayInput input,
  ) async {
    final response = await client.putRequest(
      '${HTTPConstants.dreamYogaProspectiveDays}/${_seg(practiceDate)}',
      body: input.toJson(),
    );
    final rawDay = response['day'];
    if (rawDay is! Map) throw const UnknownError();
    return DreamYogaProspectiveDay.fromJson(Map<String, dynamic>.from(rawDay));
  }

  @override
  Future<DreamYogaProspectiveDay> incrementDaytimeCheck(
    String practiceDate,
  ) async {
    final response = await client.postRequest(
      '${HTTPConstants.dreamYogaProspectiveDays}/${_seg(practiceDate)}/check',
      body: const <String, dynamic>{},
    );
    final rawDay = response['day'];
    if (rawDay is! Map) throw const UnknownError();
    return DreamYogaProspectiveDay.fromJson(Map<String, dynamic>.from(rawDay));
  }

  @override
  Future<DreamYogaNightSession?> fetchNightSession(String practiceDate) async {
    final response = await client.getRequest(
      '${HTTPConstants.dreamYogaNightSessions}/${_seg(practiceDate)}',
    );
    final rawSession = response['session'];
    if (rawSession == null) return null;
    if (rawSession is! Map) throw const UnknownError();
    return DreamYogaNightSession.fromJson(
      Map<String, dynamic>.from(rawSession),
    );
  }

  @override
  Future<DreamYogaNightSession> upsertNightSession(
    String practiceDate,
    UpsertDreamYogaNightSessionInput input,
  ) async {
    final response = await client.putRequest(
      '${HTTPConstants.dreamYogaNightSessions}/${_seg(practiceDate)}',
      body: input.toJson(),
    );
    final rawSession = response['session'];
    if (rawSession is! Map) throw const UnknownError();
    return DreamYogaNightSession.fromJson(
      Map<String, dynamic>.from(rawSession),
    );
  }

  @override
  Future<DreamYogaPatternsSummary> fetchPatterns({
    int days = 30,
    String? today,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.dreamYogaPatterns,
      queryParams: {
        'days': '$days',
        if (today != null && today.isNotEmpty) 'today': today,
      },
    );
    final rawSummary = response['summary'] is Map
        ? Map<String, dynamic>.from(response['summary'] as Map)
        : response;
    return DreamYogaPatternsSummary.fromJson(rawSummary);
  }

  Map<String, dynamic>? _readEnvelope({
    required String key,
    required String accountId,
    required String brandKey,
  }) {
    final normalizedAccount = accountId.trim();
    if (normalizedAccount.isEmpty) return null;
    final raw = prefs?.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['brand'] != brandKey ||
          decoded['accountId'] != normalizedAccount) {
        return null;
      }
      final data = decoded['data'];
      if (data is! Map) return null;
      return Map<String, dynamic>.from(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeEnvelope({
    required String key,
    required String accountId,
    required String brandKey,
    required Map<String, dynamic> data,
  }) async {
    final normalizedAccount = accountId.trim();
    if (normalizedAccount.isEmpty) return;
    await prefs?.setString(
      key,
      jsonEncode({
        'brand': brandKey,
        'accountId': normalizedAccount,
        'data': data,
      }),
    );
  }

  @override
  DreamYogaConfig? readCachedConfig({
    required String accountId,
    String? brandKey,
  }) {
    final data = _readEnvelope(
      key: SharedPreferenceConstants.dreamYogaConfigCache,
      accountId: accountId,
      brandKey: brandKey ?? _brandKey,
    );
    return data == null ? null : DreamYogaConfig.fromJson(data);
  }

  @override
  Future<void> writeCachedConfig(
    DreamYogaConfig config, {
    required String accountId,
    String? brandKey,
  }) {
    return _writeEnvelope(
      key: SharedPreferenceConstants.dreamYogaConfigCache,
      accountId: accountId,
      brandKey: brandKey ?? _brandKey,
      data: config.toJson(),
    );
  }

  @override
  DreamYogaUserSettings? readCachedSettings({
    required String accountId,
    String? brandKey,
  }) {
    final data = _readEnvelope(
      key: SharedPreferenceConstants.dreamYogaSettingsCache,
      accountId: accountId,
      brandKey: brandKey ?? _brandKey,
    );
    return data == null ? null : DreamYogaUserSettings.fromJson(data);
  }

  @override
  Future<void> writeCachedSettings(
    DreamYogaUserSettings settings, {
    required String accountId,
    String? brandKey,
  }) {
    return _writeEnvelope(
      key: SharedPreferenceConstants.dreamYogaSettingsCache,
      accountId: accountId,
      brandKey: brandKey ?? _brandKey,
      data: settings.toJson(),
    );
  }

  @override
  Future<void> clearCache() async {
    await prefs?.remove(SharedPreferenceConstants.dreamYogaConfigCache);
    await prefs?.remove(SharedPreferenceConstants.dreamYogaSettingsCache);
  }
}
