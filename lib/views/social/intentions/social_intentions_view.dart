import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/views/social/widgets/social_compose.dart';
import 'package:medito/views/social/widgets/social_feed_view.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

const kSocialIntentionMaxLength = 500;

/// Intenciones y dedicaciones: otras personas las «acompañan» y solo se ve
/// cuántas, nunca quiénes.
class SocialIntentionsView extends ConsumerWidget {
  const SocialIntentionsView({super.key});

  static const _queries = <IntentionsQuery>[
    (kind: IntentionKind.intention, mine: false),
    (kind: IntentionKind.dedication, mine: false),
    (kind: null, mine: true),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: _queries.length,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.socialIntentionsTitle),
            bottom: TabBar(
              isScrollable: true,
              tabs: [
                Tab(text: l10n.socialIntentionsTab),
                Tab(text: l10n.socialDedicationsTab),
                Tab(text: l10n.socialMyIntentions),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('social_intention_compose'),
            onPressed: () {
              final tab = DefaultTabController.of(context).index;
              showSocialComposeSheet(
                context,
                SocialIntentionComposeSheet(
                  initialKind: tab == 1
                      ? IntentionKind.dedication
                      : IntentionKind.intention,
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
            label: Text(l10n.socialPublish),
          ),
          body: AdaptivePageBody(
            maxWidth: 760,
            child: TabBarView(
              children: [
                for (final query in _queries) _IntentionsTab(query: query),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IntentionsTab extends ConsumerWidget {
  const _IntentionsTab({required this.query});

  final IntentionsQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final provider = intentionsFeedProvider(query);
    final empty = query.mine
        ? l10n.socialMyIntentionsEmpty
        : query.kind == IntentionKind.dedication
        ? l10n.socialDedicationsEmpty
        : l10n.socialIntentionsEmpty;
    return SocialFeedView<SocialIntention>(
      feed: ref.watch(provider),
      emptyText: empty,
      onRefresh: () async {
        ref.invalidate(provider);
        try {
          await ref.read(provider.future);
        } catch (_) {
          // El error ya se muestra en la lista.
        }
      },
      onLoadMore: ref.read(provider.notifier).loadMore,
      header: [
        const Padding(
          padding: EdgeInsets.fromLTRB(padding16, padding8, padding16, 0),
          child: SocialMutedBanner(),
        ),
        if (query.mine)
          const SocialPendingList(kind: SocialPendingKind.intention),
      ],
      itemBuilder: (context, intention) =>
          SocialIntentionCard(intention: intention, query: query),
    );
  }
}

class SocialIntentionCard extends ConsumerWidget {
  const SocialIntentionCard({
    super.key,
    required this.intention,
    required this.query,
  });

  final SocialIntention intention;
  final IntentionsQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final actions = ref.read(socialActionsProvider);
    final author = intention.author;
    return Card(
      key: ValueKey('social_intention_${intention.id}'),
      margin: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: padding8,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(padding16, padding8, 0, padding8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SocialAuthorLine(
              author: author,
              date: intention.createdAt,
              trailing: SocialItemMenu(
                actions: socialItemActions(
                  mine: intention.mine,
                  author: author,
                ),
                onSelected: (action) async {
                  switch (action) {
                    case SocialItemAction.report:
                      await reportSocialItem(
                        context,
                        target: SocialReportTarget.intention,
                        id: intention.id,
                      );
                    case SocialItemAction.block:
                      if (author != null) {
                        await blockSocialAuthor(context, ref, author);
                      }
                    case SocialItemAction.delete:
                      await deleteSocialItem(
                        context,
                        () => actions.deleteIntention(intention.id),
                      );
                  }
                },
              ),
            ),
            Text(
              intention.kind == IntentionKind.dedication
                  ? l10n.socialKindDedication
                  : l10n.socialKindIntention,
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.brandAccent,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: padding16, top: 4),
              child: Text(intention.body, style: theme.textTheme.bodyLarge),
            ),
            if (intention.mine && intention.anonymous)
              Padding(
                padding: const EdgeInsets.only(right: padding16, top: 4),
                child: Text(
                  l10n.socialPublishAnonymously,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Row(
              children: [
                TextButton.icon(
                  key: ValueKey('social_accompany_${intention.id}'),
                  onPressed: () async {
                    try {
                      await actions.toggleAccompany(intention, query);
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
                    intention.accompaniedByMe ? Icons.spa : Icons.spa_outlined,
                    size: 18,
                  ),
                  label: Text(
                    intention.accompaniedByMe
                        ? l10n.socialAccompanying
                        : l10n.socialAccompany,
                  ),
                ),
                Flexible(
                  child: Text(
                    l10n.socialAccompanyCount(intention.accompanyCount),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Redacción de una intención o dedicación, con «Publicar sin mi nombre».
class SocialIntentionComposeSheet extends StatefulWidget {
  const SocialIntentionComposeSheet({super.key, required this.initialKind});

  final IntentionKind initialKind;

  @override
  State<SocialIntentionComposeSheet> createState() =>
      _SocialIntentionComposeSheetState();
}

class _SocialIntentionComposeSheetState
    extends State<SocialIntentionComposeSheet> {
  late IntentionKind _kind = widget.initialKind;
  bool _anonymous = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return SocialComposeSheet(
      title: l10n.socialComposeIntentionTitle,
      hint: l10n.socialIntentionHint,
      submitLabel: l10n.socialPublish,
      maxLength: kSocialIntentionMaxLength,
      buildItem: (key, body, at) => SocialPendingItem(
        clientKey: key,
        kind: SocialPendingKind.intention,
        body: body,
        firstAttemptAt: at,
        intentionKind: _kind.wire,
        anonymous: _anonymous,
      ),
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<IntentionKind>(
            key: const ValueKey('social_intention_kind'),
            segments: [
              ButtonSegment(
                value: IntentionKind.intention,
                label: Text(l10n.socialKindIntention),
              ),
              ButtonSegment(
                value: IntentionKind.dedication,
                label: Text(l10n.socialKindDedication),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (value) => setState(() => _kind = value.first),
          ),
          SwitchListTile(
            key: const ValueKey('social_intention_anonymous'),
            value: _anonymous,
            onChanged: (value) => setState(() => _anonymous = value),
            title: Text(l10n.socialPublishAnonymously),
            contentPadding: EdgeInsets.zero,
          ),
          Text(
            l10n.socialAnonymousNote,
            key: const ValueKey('social_anonymous_note'),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
