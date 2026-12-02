import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/views/social/social_gate.dart';
import 'package:medito/views/social/wall/social_post_detail_view.dart';
import 'package:medito/views/social/widgets/social_compose.dart';
import 'package:medito/views/social/widgets/social_feed_view.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

const kSocialPostMaxLength = 2000;

/// Muro: lo que comparte la comunidad, del más nuevo al más antiguo.
class SocialWallView extends ConsumerWidget {
  const SocialWallView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final feed = ref.watch(wallFeedProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialWallTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('social_wall_compose'),
        onPressed: () => showSocialComposeSheet(
          context,
          SocialComposeSheet(
            title: l10n.socialComposePostTitle,
            hint: l10n.socialComposePostHint,
            submitLabel: l10n.socialPublish,
            maxLength: kSocialPostMaxLength,
            buildItem: (key, body, at) => SocialPendingItem(
              clientKey: key,
              kind: SocialPendingKind.post,
              body: body,
              firstAttemptAt: at,
            ),
          ),
        ),
        icon: const Icon(Icons.edit_outlined),
        label: Text(l10n.socialPublish),
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: SocialFeedView<SocialPost>(
          feed: feed,
          emptyText: l10n.socialWallEmpty,
          onRefresh: () async {
            ref.invalidate(wallFeedProvider);
            try {
              await ref.read(wallFeedProvider.future);
            } catch (_) {
              // El error ya se muestra en la lista.
            }
          },
          onLoadMore: ref.read(wallFeedProvider.notifier).loadMore,
          header: const [
            Padding(
              padding: EdgeInsets.fromLTRB(padding16, padding8, padding16, 0),
              child: SocialMutedBanner(),
            ),
            SocialPendingList(kind: SocialPendingKind.post),
          ],
          itemBuilder: (context, post) => SocialPostCard(
            post: post,
            onOpen: () => Navigator.of(context).push(
              MaterialPageRoute(
                // También pasa por la puerta: si llega una expulsión, el
                // detalle y su redacción desaparecen (CM-78).
                builder: (_) => SocialGate(
                  title: l10n.socialWallTitle,
                  builder: (_) => SocialPostDetailView(postId: post.id),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Una publicación: autor, texto sin formato, «Gracias» y comentarios.
class SocialPostCard extends ConsumerWidget {
  const SocialPostCard({
    super.key,
    required this.post,
    this.onOpen,
    this.onDeleted,
  });

  final SocialPost post;

  /// Abre el detalle; `null` cuando ya se está en el detalle.
  final VoidCallback? onOpen;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final actions = ref.read(socialActionsProvider);
    return Card(
      key: ValueKey('social_post_${post.id}'),
      margin: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: padding8,
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(padding16, padding8, 0, padding8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SocialAuthorLine(
                author: post.author,
                date: post.createdAt,
                trailing: SocialItemMenu(
                  actions: socialItemActions(
                    mine: post.mine,
                    author: post.author,
                  ),
                  onSelected: (action) async {
                    switch (action) {
                      case SocialItemAction.report:
                        await reportSocialItem(
                          context,
                          target: SocialReportTarget.post,
                          id: post.id,
                        );
                      case SocialItemAction.block:
                        await blockSocialAuthor(context, ref, post.author);
                      case SocialItemAction.delete:
                        await deleteSocialItem(context, () async {
                          await actions.deletePost(post.id);
                          onDeleted?.call();
                        });
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: padding16),
                // Texto plano: sin Markdown ni enlaces que se puedan tocar.
                child: Text(post.body, style: theme.textTheme.bodyLarge),
              ),
              Row(
                children: [
                  TextButton.icon(
                    key: ValueKey('social_thanks_${post.id}'),
                    onPressed: () async {
                      try {
                        await actions.toggleReaction(post);
                      } catch (e) {
                        if (context.mounted) {
                          showSocialSnack(
                            context,
                            socialErrorMessage(context, e),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      post.reactedByMe ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                    ),
                    label: Text(
                      '${l10n.socialThanks} · ${post.reactionCount}',
                      semanticsLabel: l10n.socialThanksCount(
                        post.reactionCount,
                      ),
                    ),
                  ),
                  const SizedBox(width: padding8),
                  Text(
                    l10n.socialCommentsCount(post.commentCount),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
