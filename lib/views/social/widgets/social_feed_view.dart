import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/social/social_feed.dart';
import 'package:medito/views/social/widgets/social_messages.dart';

/// Lista social con jalar para refrescar, «Cargar más», estado vacío y error.
class SocialFeedView<T> extends StatelessWidget {
  const SocialFeedView({
    super.key,
    required this.feed,
    required this.itemBuilder,
    required this.emptyText,
    required this.onRefresh,
    required this.onLoadMore,
    this.header = const [],
    this.bottomPadding = 96,
  });

  final AsyncValue<SocialFeed<T>> feed;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final List<Widget> header;

  /// Espacio al final para que el botón flotante no tape el último elemento.
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final List<Widget> body = feed.when(
      data: (value) => [
        if (value.items.isEmpty && !value.hasMore)
          Padding(
            padding: const EdgeInsets.all(padding24),
            child: Center(child: Text(emptyText, textAlign: TextAlign.center)),
          ),
        for (final item in value.items) itemBuilder(context, item),
        if (value.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(padding16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (value.hasMore)
          Padding(
            padding: const EdgeInsets.all(padding16),
            child: Center(
              child: TextButton(
                key: const ValueKey('social_load_more'),
                onPressed: onLoadMore,
                child: Text(
                  value.loadMoreFailed
                      ? l10n.socialLoadMoreFailed
                      : l10n.socialLoadMore,
                ),
              ),
            ),
          ),
      ],
      error: (error, _) => [
        Padding(
          padding: const EdgeInsets.all(padding24),
          child: Column(
            children: [
              Text(
                socialErrorMessage(context, error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: padding8),
              TextButton(
                key: const ValueKey('social_retry_load'),
                onPressed: onRefresh,
                child: Text(l10n.socialTryAgain),
              ),
            ],
          ),
        ),
      ],
      loading: () => const [
        Padding(
          padding: EdgeInsets.all(padding24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    );
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + bottomPadding,
        ),
        children: [...header, ...body],
      ),
    );
  }
}
