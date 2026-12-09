import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/journeys/journey_models.dart';
import 'package:medito/services/network/http_api_service.dart';

/// HTTP contract for guided journeys (`/medito/v1/journeys`).
abstract class JourneysRepository {
  Future<List<JourneySummary>> fetchJourneys();

  Future<JourneyDetail> fetchJourneyDetail(String id);

  Future<JourneyEnrollmentResult> enroll(String id);

  Future<JourneyStepCompletionResult> completeStep({
    required String journeyId,
    required String stepId,
  });
}

class JourneysRepositoryImpl implements JourneysRepository {
  JourneysRepositoryImpl({required this.client});

  final HttpApiService client;

  static String _seg(String id) => Uri.encodeComponent(id);

  @override
  Future<List<JourneySummary>> fetchJourneys() async {
    final response = await client.getRequest(HTTPConstants.journeys);
    final rawList =
        response['results'] ?? response['journeys'] ?? response['items'];
    return JourneySummary.listFromJson(rawList);
  }

  @override
  Future<JourneyDetail> fetchJourneyDetail(String id) async {
    final response = await client.getRequest(
      '${HTTPConstants.journeys}/${_seg(id)}',
    );
    final rawJourney = response['journey'] is Map
        ? Map<String, dynamic>.from(response['journey'] as Map)
        : response;
    final parsed = JourneyDetail.tryParse(rawJourney);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }

  @override
  Future<JourneyEnrollmentResult> enroll(String id) async {
    final response = await client.postRequest(
      '${HTTPConstants.journeys}/${_seg(id)}/enroll',
      body: const <String, dynamic>{},
    );
    return JourneyEnrollmentResult.fromJson(response);
  }

  @override
  Future<JourneyStepCompletionResult> completeStep({
    required String journeyId,
    required String stepId,
  }) async {
    final response = await client.postRequest(
      '${HTTPConstants.journeys}/${_seg(journeyId)}/steps/${_seg(stepId)}/complete',
      body: const <String, dynamic>{},
    );
    return JourneyStepCompletionResult.fromJson(
      response,
      fallbackStepId: stepId,
    );
  }
}

final journeysRepositoryProvider = Provider<JourneysRepository>((ref) {
  return JourneysRepositoryImpl(client: HttpApiService());
});
