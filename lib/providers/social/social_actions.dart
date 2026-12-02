import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_error_code.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/providers/social/social_pending_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/repositories/social/social_repository.dart';
import 'package:medito/utils/logger.dart';

/// Cómo terminó un envío.
enum SocialSendStatus {
  /// El servidor lo guardó (o ya lo tenía con esa llave).
  sent,

  /// Era el reintento de algo que la persona ya borró: no se recrea.
  replayDeleted,

  /// El servidor lo rechazó con motivo; ver [SocialSendResult.error].
  rejected,

  /// No hubo respuesta clara; queda pendiente para «Reintentar».
  pending,

  /// Pasaron 24 horas desde el primer intento: la llave ya no se manda.
  expired,

  /// Cambió la cuenta o se salió de la comunidad mientras se enviaba.
  discarded,
}

typedef SocialSendResult = ({SocialSendStatus status, ApiRejectedError? error});

/// Acciones de la comunidad que escriben en el servidor. Cada una anota la
/// generación social antes de esperar y descarta la respuesta si cambió.
final socialActionsProvider = Provider<SocialActions>(SocialActions.new);

class SocialActions {
  SocialActions(this._ref);

  final Ref _ref;

  SocialRepository get _repository => _ref.read(socialRepositoryProvider);

  /// Elementos con un «Gracias» o «Acompañar» en camino: uno a la vez por
  /// elemento, para que una respuesta vieja no pise a la nueva (CM-68).
  final _toggling = <String>{};

  DateTime _now() => _ref.read(socialClockProvider)();

  /// Si un rechazo significa que el perfil cambió (expulsión, sin nombre),
  /// el perfil se vuelve a pedir para que la puerta lo muestre.
  void noteRejection(ApiRejectedError error) {
    if (error.code == SocialErrorCode.banned ||
        error.code == SocialErrorCode.muted ||
        error.code == SocialErrorCode.nameRequired) {
      _ref.invalidate(socialProfileProvider);
    }
  }

  /// Envía algo nuevo o reintenta uno pendiente, siempre con su misma llave.
  ///
  /// Sin respuesta clara el elemento queda pendiente. Un rechazo con motivo
  /// no cambia la lista de pendientes: lo nuevo no se guarda y lo que ya
  /// estaba pendiente sigue ahí para copiar su texto o descartarlo.
  ///
  /// Un `not_found` (la publicación ya no está) tampoco deja pendiente: no
  /// hay a dónde reintentar (CM-70).
  Future<SocialSendResult> send(SocialPendingItem item) async {
    final owner = item.owner;
    if (owner != null && owner != _ref.read(socialAccountIdProvider)) {
      // De otra cuenta: nunca se reenvía (CM-64).
      return (status: SocialSendStatus.discarded, error: null);
    }
    if (!item.canRetryAt(_now())) {
      return (status: SocialSendStatus.expired, error: null);
    }
    final generation = _ref.socialGeneration;
    try {
      final result = await _create(item);
      if (!_ref.isSocialCurrent(generation)) {
        return (status: SocialSendStatus.discarded, error: null);
      }
      _ref.read(socialPendingProvider.notifier).remove(item.clientKey);
      return (status: _apply(item, result), error: null);
    } on ApiRejectedError catch (e) {
      if (!_ref.isSocialCurrent(generation)) {
        return (status: SocialSendStatus.discarded, error: null);
      }
      noteRejection(e);
      if (e.code == SocialErrorCode.notFound) _forgetGoneParent(item);
      return (status: SocialSendStatus.rejected, error: e);
    } catch (e) {
      AppLogger.w('SOCIAL', 'Send left pending: $e');
      if (!_ref.isSocialCurrent(generation)) {
        return (status: SocialSendStatus.discarded, error: null);
      }
      _ref.read(socialPendingProvider.notifier).upsert(item);
      return (status: SocialSendStatus.pending, error: null);
    }
  }

  void discardPending(String clientKey) =>
      _ref.read(socialPendingProvider.notifier).remove(clientKey);

  /// Lo que se intentaba crear ya no tiene dónde ir: se quita de pendientes
  /// y, si era un comentario, la publicación sale del muro y el detalle se
  /// vuelve a pedir para mostrar que ya no está.
  void _forgetGoneParent(SocialPendingItem item) {
    _ref.read(socialPendingProvider.notifier).remove(item.clientKey);
    final postId = item.parentId;
    if (item.kind != SocialPendingKind.comment || postId == null) return;
    if (_ref.exists(wallFeedProvider)) {
      _ref.read(wallFeedProvider.notifier).remove(postId);
    }
    final detail = socialPostProvider(postId);
    if (_ref.exists(detail)) _ref.invalidate(detail);
  }

  Future<SocialCreateResult<Object>> _create(SocialPendingItem item) async {
    final repository = _repository;
    return switch (item.kind) {
      SocialPendingKind.post => await repository.createPost(
        body: item.body,
        clientKey: item.clientKey,
      ),
      SocialPendingKind.comment => await repository.createComment(
        postId:
            item.parentId ??
            (throw const ApiRejectedError(
              statusCode: 404,
              code: SocialErrorCode.notFound,
            )),
        body: item.body,
        clientKey: item.clientKey,
      ),
      SocialPendingKind.intention => await repository.createIntention(
        kind:
            IntentionKind.fromWire(item.intentionKind) ??
            IntentionKind.intention,
        body: item.body,
        anonymous: item.anonymous,
        clientKey: item.clientKey,
      ),
      SocialPendingKind.question => await repository.askQuestion(
        body: item.body,
        shareMode:
            QuestionShareMode.fromWire(item.shareMode) ??
            QuestionShareMode.publicAnonymous,
        clientKey: item.clientKey,
      ),
    };
  }

  /// Pone lo recién creado en las listas abiertas. Solo se llama con la
  /// generación vigente.
  SocialSendStatus _apply(
    SocialPendingItem item,
    SocialCreateResult<Object> result,
  ) {
    final created = switch (result) {
      SocialCreated(:final item) => item,
      SocialReplayDeleted() => null,
    };
    switch (created) {
      case SocialPost():
        if (_ref.exists(wallFeedProvider)) {
          _ref.read(wallFeedProvider.notifier).prepend(created);
        }
      case SocialComment():
        final postId = item.parentId!;
        final comments = postCommentsProvider(postId);
        final loaded = _ref.exists(comments);
        final isNew =
            !loaded || _ref.read(comments.notifier).find(created.id) == null;
        if (loaded) _ref.read(comments.notifier).append(created);
        if (isNew) _changeCommentCount(postId, 1);
      case SocialIntention():
        _ref.invalidate(intentionsFeedProvider);
      case SocialQuestion():
        _ref.invalidate(questionsFeedProvider(QuestionScope.mine));
    }
    return created == null
        ? SocialSendStatus.replayDeleted
        : SocialSendStatus.sent;
  }

  void _patchPost(String postId, SocialPost Function(SocialPost) change) {
    if (_ref.exists(wallFeedProvider)) {
      _ref.read(wallFeedProvider.notifier).patch(postId, change);
    }
    final detail = socialPostProvider(postId);
    if (_ref.exists(detail)) _ref.read(detail.notifier).patch(change);
  }

  void _changeCommentCount(String postId, int delta) => _patchPost(
    postId,
    (p) => p.copyWith(commentCount: math.max(0, p.commentCount + delta)),
  );

  /// «Gracias»: cambia el conteo al instante y lo corrige con la respuesta;
  /// si falla lo regresa como estaba y vuelve a lanzar el error.
  /// Mientras hay uno en camino para la misma publicación, otro toque no
  /// hace nada.
  Future<void> toggleReaction(SocialPost post) async {
    final lock = 'post:${post.id}';
    if (!_toggling.add(lock)) return;
    try {
      await _toggleReaction(post);
    } finally {
      _toggling.remove(lock);
    }
  }

  Future<void> _toggleReaction(SocialPost post) async {
    final on = !post.reactedByMe;
    SocialPost shift(SocialPost p, bool value) => p.copyWith(
      reactedByMe: value,
      reactionCount: math.max(0, p.reactionCount + (value ? 1 : -1)),
    );
    final generation = _ref.socialGeneration;
    _patchPost(post.id, (p) => p.reactedByMe == on ? p : shift(p, on));
    try {
      final result = await _repository.setReaction(post.id, on: on);
      if (!_ref.isSocialCurrent(generation)) return;
      _patchPost(
        post.id,
        (p) =>
            p.copyWith(reactedByMe: result.mine, reactionCount: result.count),
      );
    } catch (e) {
      if (!_ref.isSocialCurrent(generation)) return;
      _patchPost(post.id, (p) => p.reactedByMe == on ? shift(p, !on) : p);
      if (e is ApiRejectedError) noteRejection(e);
      rethrow;
    }
  }

  /// «Acompañar»: igual que «Gracias». El cambio se aplica en todas las
  /// listas de intenciones abiertas que la muestran.
  Future<void> toggleAccompany(SocialIntention intention) async {
    final lock = 'intention:${intention.id}';
    if (!_toggling.add(lock)) return;
    try {
      await _toggleAccompany(intention);
    } finally {
      _toggling.remove(lock);
    }
  }

  /// Todas las combinaciones de la lista de intenciones.
  static final _intentionQueries = <IntentionsQuery>[
    for (final kind in <IntentionKind?>[null, ...IntentionKind.values])
      for (final mine in [false, true]) (kind: kind, mine: mine),
  ];

  Future<void> _toggleAccompany(SocialIntention intention) async {
    final on = !intention.accompaniedByMe;
    void patch(SocialIntention Function(SocialIntention) change) {
      for (final query in _intentionQueries) {
        final feed = intentionsFeedProvider(query);
        if (_ref.exists(feed)) {
          _ref.read(feed.notifier).patch(intention.id, change);
        }
      }
    }

    SocialIntention shift(SocialIntention i, bool value) => i.copyWith(
      accompaniedByMe: value,
      accompanyCount: math.max(0, i.accompanyCount + (value ? 1 : -1)),
    );
    final generation = _ref.socialGeneration;
    patch((i) => i.accompaniedByMe == on ? i : shift(i, on));
    try {
      final result = await _repository.setAccompany(intention.id, on: on);
      if (!_ref.isSocialCurrent(generation)) return;
      patch(
        (i) => i.copyWith(
          accompaniedByMe: result.mine,
          accompanyCount: result.count,
        ),
      );
    } catch (e) {
      if (!_ref.isSocialCurrent(generation)) return;
      patch((i) => i.accompaniedByMe == on ? shift(i, !on) : i);
      if (e is ApiRejectedError) noteRejection(e);
      rethrow;
    }
  }

  Future<void> deletePost(String postId) async {
    final generation = _ref.socialGeneration;
    await _repository.deletePost(postId);
    if (!_ref.isSocialCurrent(generation)) return;
    if (_ref.exists(wallFeedProvider)) {
      _ref.read(wallFeedProvider.notifier).remove(postId);
    }
  }

  Future<void> deleteComment(String postId, String commentId) async {
    final generation = _ref.socialGeneration;
    await _repository.deleteComment(commentId);
    if (!_ref.isSocialCurrent(generation)) return;
    final comments = postCommentsProvider(postId);
    if (_ref.exists(comments)) _ref.read(comments.notifier).remove(commentId);
    _changeCommentCount(postId, -1);
  }

  Future<void> deleteIntention(String id) async {
    final generation = _ref.socialGeneration;
    await _repository.deleteIntention(id);
    if (!_ref.isSocialCurrent(generation)) return;
    _ref.invalidate(intentionsFeedProvider);
  }

  Future<void> deleteQuestion(String id) async {
    final generation = _ref.socialGeneration;
    await _repository.deleteQuestion(id);
    if (!_ref.isSocialCurrent(generation)) return;
    _ref.invalidate(questionsFeedProvider);
  }

  Future<void> report({
    required SocialReportTarget target,
    required String id,
    required SocialReportReason reason,
    String? note,
  }) async {
    try {
      await _repository.report(
        target: target,
        id: id,
        reason: reason,
        note: note,
      );
    } on ApiRejectedError catch (e) {
      noteRejection(e);
      rethrow;
    }
  }

  /// Bloquea o desbloquea y avisa a todas las listas y chats (CM-35).
  Future<void> setBlock(String userId, {required bool on}) async {
    final generation = _ref.socialGeneration;
    await _repository.setBlock(userId, on: on);
    if (!_ref.isSocialCurrent(generation)) return;
    _ref.read(socialBlockEpochProvider.notifier).bump();
  }
}
