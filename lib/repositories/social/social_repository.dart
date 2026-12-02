import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/community_json.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Tamaño de página de las listas sociales (el servidor acepta hasta 50).
const kSocialPageSize = 20;

/// Acceso a `/medito/v1/community/*` (contrato K3). Los rechazos con motivo
/// llegan como [ApiRejectedError].
abstract class SocialRepository {
  Future<SocialProfile> fetchMe();

  /// Registra o cambia el nombre visible.
  Future<SocialProfile> register({
    required String name,
    required bool acceptRules,
    String? entryCode,
  });

  /// «Salir de la comunidad»: el servidor borra todo lo que escribí.
  Future<void> leave();

  Future<List<BlockedMember>> fetchBlocks();

  /// Regresa si quedó bloqueado.
  Future<bool> setBlock(String userId, {required bool on});

  Future<void> report({
    required SocialReportTarget target,
    required String id,
    required SocialReportReason reason,
    String? note,
  });

  // Muro
  Future<SocialPage<SocialPost>> fetchPosts({String? cursor, int limit});

  Future<SocialPost> fetchPost(String id);

  Future<SocialCreateResult<SocialPost>> createPost({
    required String body,
    required String clientKey,
  });

  Future<void> deletePost(String id);

  Future<SocialPage<SocialComment>> fetchComments(
    String postId, {
    String? cursor,
    int limit,
  });

  Future<SocialCreateResult<SocialComment>> createComment({
    required String postId,
    required String body,
    required String clientKey,
  });

  Future<void> deleteComment(String id);

  Future<({int count, bool mine})> setReaction(
    String postId, {
    required bool on,
  });

  // Intenciones y dedicaciones
  Future<SocialPage<SocialIntention>> fetchIntentions({
    IntentionKind? kind,
    bool mine,
    String? cursor,
    int limit,
  });

  Future<SocialCreateResult<SocialIntention>> createIntention({
    required IntentionKind kind,
    required String body,
    required bool anonymous,
    required String clientKey,
  });

  Future<void> deleteIntention(String id);

  Future<({int count, bool mine})> setAccompany(String id, {required bool on});

  // Preguntas
  Future<SocialPage<SocialQuestion>> fetchQuestions({
    required QuestionScope scope,
    String? cursor,
    int limit,
  });

  Future<SocialCreateResult<SocialQuestion>> askQuestion({
    required String body,
    required QuestionShareMode shareMode,
    required String clientKey,
  });

  Future<void> deleteQuestion(String id);
}

class SocialRepositoryImpl implements SocialRepository {
  SocialRepositoryImpl({required this.client});

  final HttpApiService client;

  static String _id(String id) => Uri.encodeComponent(id);

  static int _count(Object? value) => value is num ? value.toInt() : 0;

  /// `{ "<key>": {...} }` → el elemento; `{ "deleted": true }` → el reintento
  /// de algo ya borrado. Cualquier otra forma es un error.
  static SocialCreateResult<T> _created<T>(
    Map<String, dynamic> response,
    String key,
    T? Function(Map<String, dynamic>) parse,
  ) {
    if (response['deleted'] == true) return SocialReplayDeleted<T>();
    final raw = response[key];
    final item = raw is Map ? parse(Map<String, dynamic>.from(raw)) : null;
    if (item == null) throw const UnknownError();
    return SocialCreated<T>(item);
  }

  @override
  Future<SocialProfile> fetchMe() async {
    final response = await client.getRequest(HTTPConstants.socialMe);
    return SocialProfile.fromJson(response);
  }

  @override
  Future<SocialProfile> register({
    required String name,
    required bool acceptRules,
    String? entryCode,
  }) async {
    final response = await client.postRequest(
      HTTPConstants.socialMe,
      body: {'name': name, 'acceptRules': acceptRules, 'entryCode': ?entryCode},
    );
    return SocialProfile.fromJson(response);
  }

  @override
  Future<void> leave() async {
    await client.deleteRequest(HTTPConstants.socialMe);
  }

  @override
  Future<List<BlockedMember>> fetchBlocks() async {
    final response = await client.getRequest(HTTPConstants.socialBlocks);
    return jsonObjectList(
      response['results'],
    ).map(BlockedMember.tryParse).whereType<BlockedMember>().toList();
  }

  @override
  Future<bool> setBlock(String userId, {required bool on}) async {
    final response = await client.postRequest(
      HTTPConstants.socialBlocks,
      body: {'userId': userId, 'on': on},
    );
    final blocked = response['blocked'];
    return blocked is bool ? blocked : on;
  }

  @override
  Future<void> report({
    required SocialReportTarget target,
    required String id,
    required SocialReportReason reason,
    String? note,
  }) async {
    final trimmed = note?.trim();
    await client.postRequest(
      HTTPConstants.socialReports,
      body: {
        'targetType': target.wire,
        'targetId': id,
        'reason': reason.wire,
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      },
    );
  }

  @override
  Future<SocialPage<SocialPost>> fetchPosts({
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.socialPosts,
      queryParams: {'limit': '$limit', 'cursor': ?cursor},
    );
    return SocialPage.parse(response, SocialPost.tryParse);
  }

  @override
  Future<SocialPost> fetchPost(String id) async {
    final response = await client.getRequest(
      '${HTTPConstants.socialPosts}/${_id(id)}',
    );
    final raw = response['post'];
    final post = raw is Map
        ? SocialPost.tryParse(Map<String, dynamic>.from(raw))
        : null;
    if (post == null) throw const NotFoundError();
    return post;
  }

  @override
  Future<SocialCreateResult<SocialPost>> createPost({
    required String body,
    required String clientKey,
  }) async {
    final response = await client.postRequest(
      HTTPConstants.socialPosts,
      body: {'body': body, 'clientKey': clientKey},
    );
    return _created(response, 'post', SocialPost.tryParse);
  }

  @override
  Future<void> deletePost(String id) async {
    await client.deleteRequest('${HTTPConstants.socialPosts}/${_id(id)}');
  }

  @override
  Future<SocialPage<SocialComment>> fetchComments(
    String postId, {
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    final response = await client.getRequest(
      '${HTTPConstants.socialPosts}/${_id(postId)}/comments',
      queryParams: {'limit': '$limit', 'cursor': ?cursor},
    );
    return SocialPage.parse(response, SocialComment.tryParse);
  }

  @override
  Future<SocialCreateResult<SocialComment>> createComment({
    required String postId,
    required String body,
    required String clientKey,
  }) async {
    final response = await client.postRequest(
      '${HTTPConstants.socialPosts}/${_id(postId)}/comments',
      body: {'body': body, 'clientKey': clientKey},
    );
    return _created(response, 'comment', SocialComment.tryParse);
  }

  @override
  Future<void> deleteComment(String id) async {
    await client.deleteRequest('${HTTPConstants.socialComments}/${_id(id)}');
  }

  @override
  Future<({int count, bool mine})> setReaction(
    String postId, {
    required bool on,
  }) async {
    final response = await client.postRequest(
      '${HTTPConstants.socialPosts}/${_id(postId)}/reaction',
      body: {'on': on},
    );
    return (
      count: _count(response['reactionCount']),
      mine: jsonBool(response['reactedByMe']),
    );
  }

  @override
  Future<SocialPage<SocialIntention>> fetchIntentions({
    IntentionKind? kind,
    bool mine = false,
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.socialIntentions,
      queryParams: {
        'limit': '$limit',
        'kind': ?kind?.wire,
        if (mine) 'mine': 'true',
        'cursor': ?cursor,
      },
    );
    return SocialPage.parse(response, SocialIntention.tryParse);
  }

  @override
  Future<SocialCreateResult<SocialIntention>> createIntention({
    required IntentionKind kind,
    required String body,
    required bool anonymous,
    required String clientKey,
  }) async {
    final response = await client.postRequest(
      HTTPConstants.socialIntentions,
      body: {
        'kind': kind.wire,
        'body': body,
        'anonymous': anonymous,
        'clientKey': clientKey,
      },
    );
    return _created(response, 'intention', SocialIntention.tryParse);
  }

  @override
  Future<void> deleteIntention(String id) async {
    await client.deleteRequest('${HTTPConstants.socialIntentions}/${_id(id)}');
  }

  @override
  Future<({int count, bool mine})> setAccompany(
    String id, {
    required bool on,
  }) async {
    final response = await client.postRequest(
      '${HTTPConstants.socialIntentions}/${_id(id)}/accompany',
      body: {'on': on},
    );
    return (
      count: _count(response['accompanyCount']),
      mine: jsonBool(response['accompaniedByMe']),
    );
  }

  @override
  Future<SocialPage<SocialQuestion>> fetchQuestions({
    required QuestionScope scope,
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    final response = await client.getRequest(
      HTTPConstants.socialQuestions,
      queryParams: {'scope': scope.wire, 'limit': '$limit', 'cursor': ?cursor},
    );
    return SocialPage.parse(response, SocialQuestion.tryParse);
  }

  @override
  Future<SocialCreateResult<SocialQuestion>> askQuestion({
    required String body,
    required QuestionShareMode shareMode,
    required String clientKey,
  }) async {
    final response = await client.postRequest(
      HTTPConstants.socialQuestions,
      body: {'body': body, 'shareMode': shareMode.wire, 'clientKey': clientKey},
    );
    return _created(response, 'question', SocialQuestion.tryParse);
  }

  @override
  Future<void> deleteQuestion(String id) async {
    await client.deleteRequest('${HTTPConstants.socialQuestions}/${_id(id)}');
  }
}

final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return SocialRepositoryImpl(client: HttpApiService());
});
