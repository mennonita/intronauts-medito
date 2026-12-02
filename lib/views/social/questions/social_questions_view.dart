import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/widgets/social_compose.dart';
import 'package:medito/views/social/widgets/social_feed_view.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

const kSocialQuestionMinLength = 10;
const kSocialQuestionMaxLength = 2000;

/// Preguntas que responde el equipo: las publicadas y las mías.
class SocialQuestionsView extends ConsumerWidget {
  const SocialQuestionsView({super.key});

  static const _scopes = [QuestionScope.published, QuestionScope.mine];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: _scopes.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.socialQuestionsTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.socialQuestionsAnsweredTab),
              Tab(text: l10n.socialQuestionsMineTab),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const ValueKey('social_question_compose'),
          onPressed: () => showSocialComposeSheet(
            context,
            const SocialQuestionComposeSheet(),
          ),
          icon: const Icon(Icons.help_outline),
          label: Text(l10n.socialAskQuestion),
        ),
        body: AdaptivePageBody(
          maxWidth: 760,
          child: TabBarView(
            children: [
              for (final scope in _scopes) _QuestionsTab(scope: scope),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionsTab extends ConsumerWidget {
  const _QuestionsTab({required this.scope});

  final QuestionScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final provider = questionsFeedProvider(scope);
    final mine = scope == QuestionScope.mine;
    return SocialFeedView<SocialQuestion>(
      feed: ref.watch(provider),
      emptyText: mine ? l10n.socialMyQuestionsEmpty : l10n.socialQuestionsEmpty,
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
        if (mine) const SocialPendingList(kind: SocialPendingKind.question),
      ],
      itemBuilder: (context, question) =>
          SocialQuestionCard(question: question),
    );
  }
}

class SocialQuestionCard extends ConsumerWidget {
  const SocialQuestionCard({super.key, required this.question});

  final SocialQuestion question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    final answer = question.answer;
    final author = question.author;
    // Solo se reporta una pregunta publicada; lo propio solo se elimina.
    final actions = question.mine
        ? const {SocialItemAction.delete}
        : question.published
        ? socialItemActions(mine: false, author: author)
        : const <SocialItemAction>{};
    final statusLabel = switch (question.status) {
      QuestionStatus.pending => l10n.socialQuestionPending,
      QuestionStatus.answered => l10n.socialQuestionAnswered,
      QuestionStatus.declined => l10n.socialQuestionDeclined,
    };
    return Card(
      key: ValueKey('social_question_${question.id}'),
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
              date: question.askedAt,
              trailing: SocialItemMenu(
                actions: actions,
                onSelected: (action) async {
                  switch (action) {
                    case SocialItemAction.report:
                      await reportSocialItem(
                        context,
                        target: SocialReportTarget.question,
                        id: question.id,
                      );
                    case SocialItemAction.block:
                      if (author != null) {
                        await blockSocialAuthor(context, ref, author);
                      }
                    case SocialItemAction.delete:
                      await deleteSocialItem(
                        context,
                        () => ref
                            .read(socialActionsProvider)
                            .deleteQuestion(question.id),
                      );
                  }
                },
              ),
            ),
            if (question.mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: padding8,
                  children: [
                    Chip(
                      key: ValueKey('social_question_status_${question.id}'),
                      label: Text(statusLabel),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (question.published)
                      Chip(
                        label: Text(l10n.socialQuestionPublished),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: padding16),
              child: Text(question.body, style: theme.textTheme.bodyLarge),
            ),
            if (answer != null) ...[
              const SizedBox(height: padding8),
              Container(
                margin: const EdgeInsets.only(right: padding16),
                padding: const EdgeInsets.all(padding12),
                decoration: BoxDecoration(
                  color: context.brandAccent.withOpacityValue(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.socialAnswerLabel,
                          style: theme.textTheme.labelLarge,
                        ),
                        if (answer.author != null) ...[
                          const SizedBox(width: padding8),
                          Flexible(
                            child: Text(
                              answer.author!.name,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        if (answer.author?.staff ?? false) ...[
                          const SizedBox(width: 6),
                          SocialStaffBadge(label: l10n.socialStaffBadge),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(answer.body),
                  ],
                ),
              ),
            ],
            if (question.mine && question.declineNote != null) ...[
              const SizedBox(height: padding8),
              Padding(
                padding: const EdgeInsets.only(right: padding16),
                child: Text(
                  '${l10n.socialDeclineNoteLabel}: ${question.declineNote}',
                  key: ValueKey('social_decline_note_${question.id}'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Redacción de una pregunta con los tres modos y su explicación.
class SocialQuestionComposeSheet extends StatefulWidget {
  const SocialQuestionComposeSheet({super.key});

  @override
  State<SocialQuestionComposeSheet> createState() =>
      _SocialQuestionComposeSheetState();
}

class _SocialQuestionComposeSheetState
    extends State<SocialQuestionComposeSheet> {
  QuestionShareMode _mode = QuestionShareMode.publicAnonymous;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final options = [
      (
        QuestionShareMode.publicAnonymous,
        l10n.socialSharePublicAnonymous,
        l10n.socialSharePublicAnonymousHelp,
      ),
      (
        QuestionShareMode.publicNamed,
        l10n.socialSharePublicNamed,
        l10n.socialSharePublicNamedHelp,
      ),
      (
        QuestionShareMode.private,
        l10n.socialSharePrivate,
        l10n.socialSharePrivateHelp,
      ),
    ];
    return SocialComposeSheet(
      title: l10n.socialAskQuestionTitle,
      hint: l10n.socialQuestionHint,
      submitLabel: l10n.socialAsk,
      minLength: kSocialQuestionMinLength,
      minLengthMessage: l10n.socialQuestionMinLength,
      maxLength: kSocialQuestionMaxLength,
      buildItem: (key, body, at) => SocialPendingItem(
        clientKey: key,
        kind: SocialPendingKind.question,
        body: body,
        firstAttemptAt: at,
        shareMode: _mode.wire,
      ),
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.socialQuestionPrivacyNote,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: padding8),
          Text(l10n.socialShareModeTitle, style: theme.textTheme.titleSmall),
          RadioGroup<QuestionShareMode>(
            groupValue: _mode,
            onChanged: (value) {
              if (value != null) setState(() => _mode = value);
            },
            child: Column(
              children: [
                for (final (mode, title, help) in options)
                  RadioListTile<QuestionShareMode>(
                    key: ValueKey('social_share_${mode.wire}'),
                    value: mode,
                    title: Text(title),
                    subtitle: Text(help),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
