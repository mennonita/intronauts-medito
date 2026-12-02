import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/news_detail_view.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/community/widgets/deadline_builder.dart';
import 'package:medito/views/community/widgets/sangha_filter_chips.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/widgets.dart';

/// Comunicados, del más nuevo al más antiguo, con filtro por sangha.
class NewsListView extends ConsumerWidget {
  const NewsListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(newsSanghaFilterProvider);
    final feed = ref.watch(newsFeedProvider(filter));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityNewsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sanghasProvider);
            ref.invalidate(newsFeedProvider(filter));
            try {
              await ref.read(newsFeedProvider(filter).future);
            } catch (_) {
              // El error ya se muestra en la lista.
            }
          },
          child: ListView(
            // Deja jalar para refrescar aunque haya pocos o ningún comunicado.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + padding24,
            ),
            children: [
              SanghaFilterChips(
                selected: filter,
                onSelected: (value) =>
                    ref.read(newsSanghaFilterProvider.notifier).select(value),
              ),
              ...feed.when(
                data: (data) => [
                  // Oculta cada comunicado en cuanto vence.
                  DeadlineBuilder(
                    deadlines: data.items.map((n) => n.expiresAt),
                    builder: (context, now) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _items(context, ref, filter, data, now),
                    ),
                  ),
                ],
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.all(padding24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (err, _) => [
                  MeditoErrorWidget(
                    error: err is AppError ? err : const UnknownError(),
                    isScaffold: false,
                    onTap: () => ref.invalidate(newsFeedProvider(filter)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _items(
    BuildContext context,
    WidgetRef ref,
    String? filter,
    NewsFeed feed,
    DateTime now,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final visible = feed.items.where((n) => !n.isExpiredAt(now)).toList();
    if (visible.isEmpty && !feed.hasMore) {
      return [
        Padding(
          padding: const EdgeInsets.all(padding24),
          child: Center(child: Text(l10n.communityNoNews)),
        ),
      ];
    }
    final notifier = ref.read(newsFeedProvider(filter).notifier);
    return [
      for (final item in visible) _NewsTile(item: item),
      if (feed.isLoadingMore)
        const Padding(
          padding: EdgeInsets.all(padding16),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (feed.hasMore)
        Padding(
          padding: const EdgeInsets.all(padding16),
          child: Center(
            child: TextButton(
              key: const ValueKey('news_load_more'),
              onPressed: notifier.loadMore,
              child: Text(
                feed.loadMoreFailed
                    ? l10n.communityLoadMoreFailed
                    : l10n.communityLoadMore,
              ),
            ),
          ),
        ),
    ];
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    return ListTile(
      key: ValueKey('news_tile_${item.id}'),
      title: Text(item.title, style: theme.textTheme.titleMedium),
      subtitle: Text(
        '${sanghaLabel(context, item.sangha)} · '
        '${formatShortDate(context, item.publishedAt)}',
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => NewsDetailView(item: item))),
    );
  }
}
