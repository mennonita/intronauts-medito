import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/journal/practice_journal_models.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Optional custom PATCH transport used for tests.
typedef JournalPatchSender =
    Future<Map<String, dynamic>> Function(
      String path, {
      required Map<String, dynamic> body,
    });

/// HTTP contract for `/medito/v1/journal`.
abstract class PracticeJournalRepository {
  Future<List<PracticeJournalEntry>> fetchEntries();

  Future<PracticeJournalSummary> fetchSummary();

  Future<PracticeJournalEntry> createEntry(CreateJournalEntryInput input);

  Future<PracticeJournalEntry> updateEntry(
    String entryId,
    UpdateJournalEntryInput input,
  );
}

class PracticeJournalRepositoryImpl implements PracticeJournalRepository {
  PracticeJournalRepositoryImpl({
    required this.client,
    JournalPatchSender? patchSender,
  }) : _patchSender = patchSender;

  final HttpApiService client;
  final JournalPatchSender? _patchSender;

  static String _seg(String id) => Uri.encodeComponent(id);

  @override
  Future<List<PracticeJournalEntry>> fetchEntries() async {
    final response = await client.getRequest(HTTPConstants.journal);
    final rawList =
        response['results'] ?? response['entries'] ?? response['items'];
    return PracticeJournalEntry.listFromJson(rawList);
  }

  @override
  Future<PracticeJournalSummary> fetchSummary() async {
    final response = await client.getRequest(HTTPConstants.journalSummary);
    return PracticeJournalSummary.fromJson(response);
  }

  @override
  Future<PracticeJournalEntry> createEntry(
    CreateJournalEntryInput input,
  ) async {
    final response = await client.postRequest(
      HTTPConstants.journal,
      body: input.toJson(),
    );
    final rawEntry = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final parsed = PracticeJournalEntry.tryParse(rawEntry);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }

  @override
  Future<PracticeJournalEntry> updateEntry(
    String entryId,
    UpdateJournalEntryInput input,
  ) async {
    final path = '${HTTPConstants.journal}/${_seg(entryId)}';
    final body = input.toJson();
    final response = _patchSender != null
        ? await _patchSender(path, body: body)
        : await client.patchRequest(path, body: body);
    final rawEntry = response['entry'] is Map
        ? Map<String, dynamic>.from(response['entry'] as Map)
        : response;
    final parsed = PracticeJournalEntry.tryParse(rawEntry);
    if (parsed == null) throw const UnknownError();
    return parsed;
  }
}

final practiceJournalRepositoryProvider = Provider<PracticeJournalRepository>((
  ref,
) {
  return PracticeJournalRepositoryImpl(client: HttpApiService());
});
