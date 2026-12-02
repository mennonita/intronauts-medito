import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_feed.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/views/social/wall/social_wall_view.dart';
import 'package:medito/views/social/widgets/social_compose.dart';
import 'package:medito/views/social/widgets/social_feed_view.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:uuid/uuid.dart';

const kSocialCommentMaxLength = 1000;

/// Una publicación con sus comentarios y la caja para comentar.
class SocialPostDetailView extends ConsumerWidget {
  const SocialPostDetailView({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final post = ref.watch(socialPostProvider(postId));
    final comments = ref.watch(postCommentsProvider(postId));
    final postCard = post.when(
      data: (p) => SocialPostCard(
        post: p,
        onDeleted: () {
          if (context.mounted) Navigator.of(context).maybePop();
        },
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(padding24),
        child: Text(
          socialErrorMessage(context, e),
          key: const ValueKey('social_post_error'),
          textAlign: TextAlign.center,
        ),
      ),
      loading: () => const Padding(
        padding: EdgeInsets.all(padding24),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialPostTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: Column(
          children: [
            Expanded(
              child: SocialFeedView<SocialComment>(
                feed: post.hasError
                    ? const AsyncData(SocialFeed<SocialComment>(items: []))
                    : comments,
                bottomPadding: padding16,
                emptyText: post.hasError ? '' : l10n.socialNoComments,
                onRefresh: () async {
                  ref.invalidate(socialPostProvider(postId));
                  ref.invalidate(postCommentsProvider(postId));
                  try {
                    await ref.read(postCommentsProvider(postId).future);
                  } catch (_) {
                    // El error ya se muestra en la lista.
                  }
                },
                onLoadMore: ref
                    .read(postCommentsProvider(postId).notifier)
                    .loadMore,
                header: [
                  postCard,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      padding16,
                      padding8,
                      padding16,
                      0,
                    ),
                    child: Text(
                      l10n.socialCommentsTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
                itemBuilder: (context, comment) =>
                    _CommentTile(postId: postId, comment: comment),
              ),
            ),
            SocialPendingList(
              kind: SocialPendingKind.comment,
              parentId: postId,
            ),
            if (post.hasValue) _CommentComposer(postId: postId),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends ConsumerWidget {
  const _CommentTile({required this.postId, required this.comment});

  final String postId;
  final SocialComment comment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      key: ValueKey('social_comment_${comment.id}'),
      padding: const EdgeInsets.fromLTRB(padding16, padding8, 0, padding8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SocialAuthorLine(
            author: comment.author,
            date: comment.createdAt,
            trailing: SocialItemMenu(
              actions: socialItemActions(
                mine: comment.mine,
                author: comment.author,
              ),
              onSelected: (action) async {
                switch (action) {
                  case SocialItemAction.report:
                    await reportSocialItem(
                      context,
                      target: SocialReportTarget.comment,
                      id: comment.id,
                    );
                  case SocialItemAction.block:
                    await blockSocialAuthor(context, ref, comment.author);
                  case SocialItemAction.delete:
                    await deleteSocialItem(
                      context,
                      () => ref
                          .read(socialActionsProvider)
                          .deleteComment(postId, comment.id),
                    );
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: padding16),
            child: Text(comment.body),
          ),
        ],
      ),
    );
  }
}

/// Caja para comentar. Cada comentario nuevo tiene su llave; si el envío
/// queda sin respuesta, el texto pasa a pendientes.
class _CommentComposer extends ConsumerStatefulWidget {
  const _CommentComposer({required this.postId});

  final String postId;

  @override
  ConsumerState<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<_CommentComposer> {
  final _text = TextEditingController();
  String _clientKey = const Uuid().v4();
  DateTime? _firstAttemptAt;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _reset() {
    _text.clear();
    _clientKey = const Uuid().v4();
    _firstAttemptAt = null;
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    final at = _firstAttemptAt ??= ref.read(socialClockProvider)();
    setState(() => _sending = true);
    final result = await ref
        .read(socialActionsProvider)
        .send(
          SocialPendingItem(
            clientKey: _clientKey,
            kind: SocialPendingKind.comment,
            body: body,
            parentId: widget.postId,
            firstAttemptAt: at,
          ),
        );
    if (!mounted) return;
    setState(() {
      _sending = false;
      // Si se rechazó con motivo o venció el plazo, el texto se queda para
      // corregirlo o copiarlo, y el siguiente intento lleva otra llave
      // (CM-81). El campo no se puede editar durante el envío, así que
      // limpiar no borra nada escrito después (CM-69).
      if (result.status == SocialSendStatus.rejected ||
          result.status == SocialSendStatus.expired) {
        _clientKey = const Uuid().v4();
        _firstAttemptAt = null;
      } else {
        _reset();
      }
    });
    reportSocialSend(context, result, SocialPendingKind.comment);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final muted =
        ref
            .watch(socialProfileProvider)
            .value
            ?.isMutedAt(ref.read(socialClockProvider)()) ??
        false;
    final body = _text.text.trim();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          padding16,
          padding8,
          padding8,
          padding8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SocialMutedBanner(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('social_comment_field'),
                    controller: _text,
                    enabled: !muted,
                    readOnly: _sending,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: kSocialCommentMaxLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.socialCommentHint,
                      counterText: '',
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('social_comment_send'),
                  tooltip: l10n.socialSend,
                  onPressed: body.isEmpty || _sending || muted ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
