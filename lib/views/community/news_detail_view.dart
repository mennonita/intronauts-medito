import 'package:flutter/material.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/community/widgets/deadline_builder.dart';
import 'package:medito/views/community/widgets/safe_markdown.dart';
import 'package:medito/views/community/widgets/sangha_filter_chips.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Un comunicado completo; el texto se muestra como Markdown seguro (sin
/// imágenes; enlaces solo https al tocarlos).
class NewsDetailView extends StatelessWidget {
  const NewsDetailView({super.key, required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(color: onSurface);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityNewsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        // Si vence mientras está abierto, el contenido se reemplaza por el
        // aviso de vencido.
        child: DeadlineBuilder(
          deadlines: [item.expiresAt],
          builder: (context, now) {
            if (item.isExpiredAt(now)) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(padding24),
                  child: Text(
                    l10n.communityNewsExpired,
                    key: const ValueKey('news_expired'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(
                padding16,
                padding16,
                padding16,
                MediaQuery.paddingOf(context).bottom + padding24,
              ),
              children: [
                Text(item.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: padding8),
                Text(
                  '${sanghaLabel(context, item.sangha)} · '
                  '${formatLongDate(context, item.publishedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: onSurface.withOpacityValue(0.7),
                  ),
                ),
                const SizedBox(height: padding16),
                SafeMarkdown(
                  key: const ValueKey('news_body'),
                  data: item.body,
                  style: bodyStyle,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
