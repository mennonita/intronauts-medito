import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/text_reader_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/widgets.dart';

/// Lista de textos y oraciones de la instalación.
class TextsListView extends ConsumerWidget {
  const TextsListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final texts = ref.watch(textsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityTextsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: texts.when(
          data: (items) {
            if (items.isEmpty) {
              return Center(child: Text(l10n.communityNoTexts));
            }
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(textsProvider);
                try {
                  await ref.read(textsProvider.future);
                } catch (_) {
                  // El error se muestra en la pantalla.
                }
              },
              child: ListView.builder(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + padding24,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final text = items[index];
                  return ListTile(
                    key: ValueKey('text_tile_${text.id}'),
                    title: Text(text.title, style: theme.textTheme.titleMedium),
                    subtitle: text.summary == null
                        ? null
                        : Text(
                            text.summary!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withOpacityValue(0.7),
                            ),
                          ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            TextReaderView(textId: text.id, title: text.title),
                      ),
                    ),
                  );
                },
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => MeditoErrorWidget(
            error: err is AppError ? err : const UnknownError(),
            isScaffold: false,
            onTap: () => ref.invalidate(textsProvider),
          ),
        ),
      ),
    );
  }
}
