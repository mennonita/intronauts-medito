import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/constants/network_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/models/community/community_json.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Ruta base para las plegarias del Bardo (`/medito/v1/bardo`).
const String kBardoEndpoint = 'bardo';

/// Contrato de acceso HTTP a `/medito/v1/bardo`.
abstract class BardoRepository {
  Future<List<BardoEntry>> fetchEntries({DateTime? now});

  Future<BardoEntry> createEntry(CreateBardoEntryInput input, {DateTime? now});

  Future<BardoEntry> updateEntry(
    String id,
    UpdateBardoEntryInput input, {
    DateTime? now,
  });

  Future<BardoDedicationResult> dedicateMerit({
    required String entryId,
    String? sessionId,
    String? note,
    DateTime? now,
  });
}

/// Función opcional para pruebas o transporte PATCH personalizado.
typedef BardoPatchSender =
    Future<Map<String, dynamic>> Function(
      String path, {
      required Map<String, dynamic> body,
    });

class BardoRepositoryImpl implements BardoRepository {
  BardoRepositoryImpl({required this.client, BardoPatchSender? patchSender})
    : _patchSender = patchSender;

  final HttpApiService client;
  final BardoPatchSender? _patchSender;

  static String _id(String id) => Uri.encodeComponent(id);

  @override
  Future<List<BardoEntry>> fetchEntries({DateTime? now}) async {
    final response = await client.getRequest(kBardoEndpoint);
    final rawList =
        response['results'] ?? response['entries'] ?? response['items'];
    return BardoEntry.listFromJson(rawList, now: now);
  }

  @override
  Future<BardoEntry> createEntry(
    CreateBardoEntryInput input, {
    DateTime? now,
  }) async {
    final response = await client.postRequest(
      kBardoEndpoint,
      body: input.toJson(),
    );
    final rawEntry = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final parsed = BardoEntry.tryParse(rawEntry, now: now);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }

  @override
  Future<BardoEntry> updateEntry(
    String id,
    UpdateBardoEntryInput input, {
    DateTime? now,
  }) async {
    final path = '$kBardoEndpoint/${_id(id)}';
    final body = input.toJson();
    final response = _patchSender != null
        ? await _patchSender(path, body: body)
        : await _sendPatch(path, body: body);
    final rawEntry = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final parsed = BardoEntry.tryParse(rawEntry, now: now);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }

  @override
  Future<BardoDedicationResult> dedicateMerit({
    required String entryId,
    String? sessionId,
    String? note,
    DateTime? now,
  }) async {
    final trimmedSession = sessionId?.trim();
    final trimmedNote = note?.trim();
    final response = await client.postRequest(
      '$kBardoEndpoint/${_id(entryId)}/dedicate',
      body: {
        if (trimmedSession != null && trimmedSession.isNotEmpty)
          'sessionId': trimmedSession,
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      },
    );

    BardoEntry? entry;
    if (response['entry'] is Map) {
      entry = BardoEntry.tryParse(
        Map<String, dynamic>.from(response['entry'] as Map),
        now: now,
      );
    }

    final meritRaw = response['meritCount'];
    final meritCount = meritRaw is num
        ? meritRaw.toInt()
        : entry?.meritCount;
    final alreadyDedicated =
        jsonBool(response['alreadyDedicated']) ||
        jsonBool(response['idempotentReplay']);
    final userDedicated = response.containsKey('userDedicated')
        ? jsonBool(response['userDedicated'])
        : response.containsKey('dedicatedByMe')
        ? jsonBool(response['dedicatedByMe'])
        : true;

    return BardoDedicationResult(
      meritCount: meritCount,
      userDedicated: userDedicated,
      alreadyDedicated: alreadyDedicated,
      entry: entry,
    );
  }

  Future<Map<String, dynamic>> _sendPatch(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    final httpClient = HttpClient();
    try {
      final uri = Uri.parse('$contentBaseUrl$path');
      final request = await httpClient
          .patchUrl(uri)
          .timeout(kTimeoutDuration);
      request.headers.set(kContentTypeHeader, ContentType.json.toString());
      final token = client.accessToken;
      if (token != null && token.isNotEmpty) {
        request.headers.set(kAuthorizationHeader, 'Bearer $token');
      }
      request.write(jsonEncode(body));
      final response = await request.close().timeout(kTimeoutDuration);
      final raw = await response.transform(utf8.decoder).join();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (raw.trim().isEmpty) return <String, dynamic>{};
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        throw const UnknownError();
      }

      if (response.statusCode == HttpStatus.unauthorized) {
        throw const UnauthorizedError();
      }
      if (response.statusCode == HttpStatus.notFound) {
        throw const NotFoundError();
      }

      String? code;
      String? message;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          code = jsonNonEmptyString(decoded['code']);
          message =
              jsonNonEmptyString(decoded['message']) ??
              jsonNonEmptyString(decoded['error']);
        }
      } catch (_) {
        // Sin cuerpo JSON estructurado.
      }
      if (code != null) {
        throw ApiRejectedError(
          code: code,
          statusCode: response.statusCode,
          message: message ?? 'No se pudo completar la operación.',
        );
      }
      throw const UnknownError();
    } finally {
      httpClient.close(force: true);
    }
  }
}

final bardoRepositoryProvider = Provider<BardoRepository>((ref) {
  return BardoRepositoryImpl(client: HttpApiService());
});
