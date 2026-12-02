import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/repositories/social/social_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../community/fake_community_repository.dart';

final kSocialNow = DateTime.utc(2026, 12, 2, 12);

SocialAuthor member(String id, String name, {bool staff = false}) =>
    SocialAuthor(id: id, name: name, staff: staff);

SocialPost post(
  String id, {
  SocialAuthor? author,
  String body = 'Texto de prueba',
  bool mine = false,
  int reactions = 0,
  bool reacted = false,
  int comments = 0,
}) => SocialPost(
  id: id,
  author: author ?? member('u-$id', 'Persona de Prueba'),
  body: body,
  createdAt: kSocialNow,
  mine: mine,
  reactionCount: reactions,
  reactedByMe: reacted,
  commentCount: comments,
);

/// Repositorio social en memoria. Cada respuesta se puede demorar con
/// [gate] o fallar con [errors] por nombre de método.
class FakeSocialRepository implements SocialRepository {
  SocialProfile profile = const SocialProfile(
    registered: true,
    name: 'Persona de Prueba',
    memberCode: 'ABCD2345',
    rulesText: 'Trata a todas las personas con respeto.',
  );
  SocialProfile? registerResult;

  List<SocialPost> posts = [];
  String? postsNextCursor;
  Map<String, List<SocialComment>> comments = {};
  Map<String, String?> commentsNextCursor = {};
  List<SocialIntention> intentions = [];
  List<SocialQuestion> publishedQuestions = [];
  List<SocialQuestion> myQuestions = [];
  List<BlockedMember> blocks = [];

  /// Respuesta de un `create*`: `null` = crea el elemento normal.
  SocialCreateResult<Object>? createOverride;

  /// Errores por método (`fetchMe`, `createPost`, `setReaction`, …).
  final errors = <String, Object>{};

  /// Si un método tiene compuerta, espera a que se complete.
  final gates = <String, Completer<void>>{};

  final calls = <String>[];
  final sent = <({String method, Map<String, Object?> args})>[];
  ({int count, bool mine})? reactionResult;

  Future<void> _enter(
    String method, [
    Map<String, Object?> args = const {},
  ]) async {
    calls.add(method);
    sent.add((method: method, args: args));
    final gate = gates[method];
    if (gate != null) await gate.future;
    final error = errors[method];
    if (error != null) throw error;
  }

  int count(String method) => calls.where((c) => c == method).length;

  @override
  Future<SocialProfile> fetchMe() async {
    // Lo que el servidor tenía cuando llegó la petición.
    final snapshot = profile;
    await _enter('fetchMe');
    return snapshot;
  }

  @override
  Future<SocialProfile> register({
    required String name,
    required bool acceptRules,
    String? entryCode,
  }) async {
    await _enter('register', {
      'name': name,
      'acceptRules': acceptRules,
      'entryCode': entryCode,
    });
    final result = registerResult;
    if (result != null) return result;
    return profile = SocialProfile(
      registered: true,
      name: name,
      memberCode: 'ABCD2345',
      rulesText: profile.rulesText,
    );
  }

  @override
  Future<void> leave() => _enter('leave');

  @override
  Future<List<BlockedMember>> fetchBlocks() async {
    await _enter('fetchBlocks');
    return blocks;
  }

  @override
  Future<bool> setBlock(String userId, {required bool on}) async {
    await _enter('setBlock', {'userId': userId, 'on': on});
    if (!on) blocks = blocks.where((b) => b.userId != userId).toList();
    return on;
  }

  @override
  Future<void> report({
    required SocialReportTarget target,
    required String id,
    required SocialReportReason reason,
    String? note,
  }) => _enter('report', {
    'target': target.wire,
    'id': id,
    'reason': reason.wire,
    'note': note,
  });

  @override
  Future<SocialPage<SocialPost>> fetchPosts({
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    await _enter('fetchPosts', {'cursor': cursor});
    return SocialPage(results: posts, nextCursor: postsNextCursor);
  }

  @override
  Future<SocialPost> fetchPost(String id) async {
    await _enter('fetchPost', {'id': id});
    return posts.firstWhere((p) => p.id == id);
  }

  SocialCreateResult<T> _created<T extends Object>(T item) {
    final override = createOverride;
    if (override is SocialReplayDeleted) return SocialReplayDeleted<T>();
    if (override is SocialCreated<Object> && override.item is T) {
      return SocialCreated<T>(override.item as T);
    }
    return SocialCreated<T>(item);
  }

  @override
  Future<SocialCreateResult<SocialPost>> createPost({
    required String body,
    required String clientKey,
  }) async {
    await _enter('createPost', {'body': body, 'clientKey': clientKey});
    return _created(
      SocialPost(
        id: 'new-$clientKey',
        author: member('me', profile.name ?? 'Yo'),
        body: body,
        createdAt: kSocialNow,
        mine: true,
      ),
    );
  }

  @override
  Future<void> deletePost(String id) => _enter('deletePost', {'id': id});

  @override
  Future<SocialPage<SocialComment>> fetchComments(
    String postId, {
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    await _enter('fetchComments', {'postId': postId, 'cursor': cursor});
    return SocialPage(
      results: comments[postId] ?? const [],
      nextCursor: commentsNextCursor[postId],
    );
  }

  @override
  Future<SocialCreateResult<SocialComment>> createComment({
    required String postId,
    required String body,
    required String clientKey,
  }) async {
    await _enter('createComment', {
      'postId': postId,
      'body': body,
      'clientKey': clientKey,
    });
    return _created(
      SocialComment(
        id: 'c-$clientKey',
        author: member('me', profile.name ?? 'Yo'),
        body: body,
        createdAt: kSocialNow,
        mine: true,
      ),
    );
  }

  @override
  Future<void> deleteComment(String id) => _enter('deleteComment', {'id': id});

  @override
  Future<({int count, bool mine})> setReaction(
    String postId, {
    required bool on,
  }) async {
    await _enter('setReaction', {'postId': postId, 'on': on});
    return reactionResult ?? (count: on ? 1 : 0, mine: on);
  }

  @override
  Future<SocialPage<SocialIntention>> fetchIntentions({
    IntentionKind? kind,
    bool mine = false,
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    await _enter('fetchIntentions', {'kind': kind?.wire, 'mine': mine});
    return SocialPage(
      results: intentions
          .where((i) => mine ? i.mine : (kind == null || i.kind == kind))
          .toList(),
    );
  }

  @override
  Future<SocialCreateResult<SocialIntention>> createIntention({
    required IntentionKind kind,
    required String body,
    required bool anonymous,
    required String clientKey,
  }) async {
    await _enter('createIntention', {
      'kind': kind.wire,
      'body': body,
      'anonymous': anonymous,
      'clientKey': clientKey,
    });
    return _created(
      SocialIntention(
        id: 'i-$clientKey',
        kind: kind,
        body: body,
        createdAt: kSocialNow,
        anonymous: anonymous,
        mine: true,
      ),
    );
  }

  @override
  Future<void> deleteIntention(String id) =>
      _enter('deleteIntention', {'id': id});

  @override
  Future<({int count, bool mine})> setAccompany(
    String id, {
    required bool on,
  }) async {
    await _enter('setAccompany', {'id': id, 'on': on});
    return (count: on ? 1 : 0, mine: on);
  }

  @override
  Future<SocialPage<SocialQuestion>> fetchQuestions({
    required QuestionScope scope,
    String? cursor,
    int limit = kSocialPageSize,
  }) async {
    await _enter('fetchQuestions', {'scope': scope.wire});
    return SocialPage(
      results: scope == QuestionScope.mine ? myQuestions : publishedQuestions,
    );
  }

  @override
  Future<SocialCreateResult<SocialQuestion>> askQuestion({
    required String body,
    required QuestionShareMode shareMode,
    required String clientKey,
  }) async {
    await _enter('askQuestion', {
      'body': body,
      'shareMode': shareMode.wire,
      'clientKey': clientKey,
    });
    return _created(
      SocialQuestion(
        id: 'q-$clientKey',
        body: body,
        askedAt: kSocialNow,
        status: QuestionStatus.pending,
        mine: true,
        shareMode: shareMode,
      ),
    );
  }

  @override
  Future<void> deleteQuestion(String id) =>
      _enter('deleteQuestion', {'id': id});
}

/// Hora fija que las pruebas pueden mover.
class TestClock {
  TestClock([DateTime? start]) : now = start ?? kSocialNow;

  DateTime now;

  DateTime call() => now;
}

/// Reemplazos comunes para probar lo social sin red ni autenticación.
Future<List<Override>> socialOverrides({
  required FakeSocialRepository repository,
  FakeCommunityRepository? community,
  TestClock? clock,
  Map<String, Object> prefs = const {},
  SharedPreferences? sharedPreferences,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs =
      sharedPreferences ?? await SharedPreferences.getInstance();
  final fixed = clock ?? TestClock();
  return [
    socialRepositoryProvider.overrideWithValue(repository),
    communityRepositoryProvider.overrideWithValue(
      community ?? FakeCommunityRepository(),
    ),
    sharedPreferencesProvider.overrideWithValue(sharedPrefs),
    socialClockProvider.overrideWithValue(fixed.call),
    socialAccountIdProvider.overrideWith(
      (ref) => ref.watch(testAccountProvider),
    ),
  ];
}

/// Cuenta simulada; una prueba la cambia para simular otra cuenta.
final testAccountProvider = NotifierProvider<TestAccountNotifier, String?>(
  TestAccountNotifier.new,
);

class TestAccountNotifier extends Notifier<String?> {
  @override
  String? build() => 'account-1';

  void set(String? id) => state = id;
}

/// App mínima en español para probar pantallas sociales.
Future<Widget> socialTestApp({
  required FakeSocialRepository repository,
  required Widget child,
  CommunityFeatures features = const CommunityFeatures(
    feed: true,
    groups: true,
    sessions: true,
    questions: true,
    intentions: true,
  ),
  TestClock? clock,
  Map<String, Object> prefs = const {},
  List<Override> overrides = const [],
}) async {
  final community = FakeCommunityRepository()..features = features;
  return ProviderScope(
    overrides: [
      ...await socialOverrides(
        repository: repository,
        community: community,
        clock: clock,
        prefs: prefs,
      ),
      ...overrides,
    ],
    retry: (_, _) => null,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}
