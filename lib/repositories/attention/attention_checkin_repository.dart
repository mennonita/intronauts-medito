import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/attention/attention_checkin_models.dart';
import 'package:medito/services/network/http_api_service.dart';

/// HTTP contract for `/medito/v1/attention/checkins`.
abstract class AttentionCheckinRepository {
  Future<List<AttentionCheckin>> fetchCheckins();

  Future<AttentionCheckin> recordCheckin(CreateAttentionCheckinInput input);
}

class AttentionCheckinRepositoryImpl implements AttentionCheckinRepository {
  AttentionCheckinRepositoryImpl({required this.client});

  final HttpApiService client;

  @override
  Future<List<AttentionCheckin>> fetchCheckins() async {
    final response = await client.getRequest(HTTPConstants.attentionCheckins);
    final rawList =
        response['results'] ?? response['checkins'] ?? response['items'];
    return AttentionCheckin.listFromJson(rawList);
  }

  @override
  Future<AttentionCheckin> recordCheckin(
    CreateAttentionCheckinInput input,
  ) async {
    final response = await client.postRequest(
      HTTPConstants.attentionCheckins,
      body: input.toJson(),
    );
    final rawCheckin = response['checkin'] is Map
        ? Map<String, dynamic>.from(response['checkin'] as Map)
        : response;
    final parsed = AttentionCheckin.tryParse(rawCheckin);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }
}

final attentionCheckinRepositoryProvider = Provider<AttentionCheckinRepository>(
  (ref) => AttentionCheckinRepositoryImpl(client: HttpApiService()),
);
