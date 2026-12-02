import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_feed.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/social_repository.dart';

Duration? _noRetry(int _, Object _) => null;

/// Muro: publicaciones de la más nueva a la más antigua.
final wallFeedProvider =
    AsyncNotifierProvider.autoDispose<WallFeedNotifier, SocialFeed<SocialPost>>(
      WallFeedNotifier.new,
      retry: _noRetry,
    );

class WallFeedNotifier extends SocialFeedNotifier<SocialPost> {
  @override
  Future<SocialPage<SocialPost>> fetchPage(String? cursor) =>
      ref.read(socialRepositoryProvider).fetchPosts(cursor: cursor);

  @override
  String idOf(SocialPost item) => item.id;
}

/// Una publicación abierta, con sus contadores al día.
final socialPostProvider = AsyncNotifierProvider.autoDispose
    .family<SocialPostNotifier, SocialPost, String>(
      SocialPostNotifier.new,
      retry: _noRetry,
    );

class SocialPostNotifier extends AsyncNotifier<SocialPost> {
  SocialPostNotifier(this.postId);

  final String postId;

  @override
  Future<SocialPost> build() {
    ref.watch(socialGenerationProvider);
    ref.watch(socialBlockEpochProvider);
    return ref.read(socialRepositoryProvider).fetchPost(postId);
  }

  void patch(SocialPost Function(SocialPost post) change) {
    final current = state.value;
    if (current != null) state = AsyncData(change(current));
  }
}

/// Comentarios de una publicación, del más antiguo al más nuevo.
final postCommentsProvider = AsyncNotifierProvider.autoDispose
    .family<PostCommentsNotifier, SocialFeed<SocialComment>, String>(
      PostCommentsNotifier.new,
      retry: _noRetry,
    );

class PostCommentsNotifier extends SocialFeedNotifier<SocialComment> {
  PostCommentsNotifier(this.postId);

  final String postId;

  @override
  Future<SocialPage<SocialComment>> fetchPage(String? cursor) =>
      ref.read(socialRepositoryProvider).fetchComments(postId, cursor: cursor);

  @override
  String idOf(SocialComment item) => item.id;
}

/// Qué lista de intenciones: por tipo, o solo las mías (`mine`).
typedef IntentionsQuery = ({IntentionKind? kind, bool mine});

final intentionsFeedProvider = AsyncNotifierProvider.autoDispose
    .family<
      IntentionsFeedNotifier,
      SocialFeed<SocialIntention>,
      IntentionsQuery
    >(IntentionsFeedNotifier.new, retry: _noRetry);

class IntentionsFeedNotifier extends SocialFeedNotifier<SocialIntention> {
  IntentionsFeedNotifier(this.query);

  final IntentionsQuery query;

  @override
  Future<SocialPage<SocialIntention>> fetchPage(String? cursor) => ref
      .read(socialRepositoryProvider)
      .fetchIntentions(kind: query.kind, mine: query.mine, cursor: cursor);

  @override
  String idOf(SocialIntention item) => item.id;
}

/// Preguntas: las respondidas y publicadas, o las mías.
final questionsFeedProvider = AsyncNotifierProvider.autoDispose
    .family<QuestionsFeedNotifier, SocialFeed<SocialQuestion>, QuestionScope>(
      QuestionsFeedNotifier.new,
      retry: _noRetry,
    );

class QuestionsFeedNotifier extends SocialFeedNotifier<SocialQuestion> {
  QuestionsFeedNotifier(this.scope);

  final QuestionScope scope;

  @override
  Future<SocialPage<SocialQuestion>> fetchPage(String? cursor) => ref
      .read(socialRepositoryProvider)
      .fetchQuestions(scope: scope, cursor: cursor);

  @override
  String idOf(SocialQuestion item) => item.id;
}
