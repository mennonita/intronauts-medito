import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/reader_preferences_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/widgets/print_sheet.dart';
import 'package:medito/views/track/track_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/widgets.dart';

/// Fuentes del sistema con glifos tibetanos (no se incluye fuente propia).
const kTibetanFontFallback = ['Noto Serif Tibetan', 'Jomolhari', 'Kailasa'];

/// Lector de un texto u oración: bloques en orden, con interruptores para
/// tibetano, fonética y traducción. Cada interruptor aparece solo si algún
/// bloque trae ese campo. Los saltos de línea se respetan tal cual.
class TextReaderView extends ConsumerWidget {
  const TextReaderView({super.key, required this.textId, this.title});

  final String textId;

  /// Título mientras carga el texto.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final detail = ref.watch(textDetailProvider(textId));
    final loaded = detail.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(loaded?.title ?? title ?? l10n.communityTextsTitle),
        actions: [
          if (loaded != null)
            TextButton.icon(
              key: const ValueKey('reader_print'),
              icon: const Icon(Icons.print_outlined),
              label: Text(l10n.communityPrint),
              onPressed: () => showPrintSheet(context, loaded),
            ),
        ],
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: detail.when(
          data: (text) => _TextReaderBody(text: text),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => MeditoErrorWidget(
            error: err is AppError ? err : const UnknownError(),
            isScaffold: false,
            onTap: () => ref.invalidate(textDetailProvider(textId)),
          ),
        ),
      ),
    );
  }
}

class _TextReaderBody extends ConsumerWidget {
  const _TextReaderBody({required this.text});

  final TextDetail text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final prefs = ref.watch(readerPreferencesProvider);
    final notifier = ref.read(readerPreferencesProvider.notifier);
    final onSurface = theme.colorScheme.onSurface;

    final showTibetan = text.hasTibetan && prefs.showTibetan;
    final showPhonetics = text.hasPhonetics && prefs.showPhonetics;
    final showTranslation = text.hasTranslation && prefs.showTranslation;

    Widget toggle(ReaderField field, String label, bool value) => FilterChip(
      key: ValueKey('reader_toggle_${field.name}'),
      label: Text(label),
      selected: value,
      onSelected: (selected) => notifier.set(field, selected),
    );

    final toggles = [
      if (text.hasTibetan)
        toggle(ReaderField.tibetan, l10n.communityShowTibetan, showTibetan),
      if (text.hasPhonetics)
        toggle(
          ReaderField.phonetics,
          l10n.communityShowPhonetics,
          showPhonetics,
        ),
      if (text.hasTranslation)
        toggle(
          ReaderField.translation,
          l10n.communityShowTranslation,
          showTranslation,
        ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        padding16,
        padding8,
        padding16,
        MediaQuery.paddingOf(context).bottom + padding24,
      ),
      children: [
        if (toggles.isNotEmpty)
          Wrap(spacing: padding8, runSpacing: padding8, children: toggles),
        if (text.body.trim().isNotEmpty) ...[
          const SizedBox(height: padding16),
          SelectableText(
            text.body,
            key: const ValueKey('reader_intro'),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: onSurface.withOpacityValue(0.85),
            ),
          ),
        ],
        for (final block in text.blocks)
          _BlockView(
            key: ValueKey('reader_block_${block.id}'),
            block: block,
            showTibetan: showTibetan,
            showPhonetics: showPhonetics,
            showTranslation: showTranslation,
          ),
        if (text.relatedTracks.isNotEmpty) ...[
          const SizedBox(height: padding24),
          Text(
            l10n.communityGuidedPractices,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final track in text.relatedTracks)
            ListTile(
              key: ValueKey('related_track_${track.id}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline),
              title: Text(track.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => TrackView(trackId: track.id)),
              ),
            ),
        ],
      ],
    );
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({
    super.key,
    required this.block,
    required this.showTibetan,
    required this.showPhonetics,
    required this.showTranslation,
  });

  final TextBlock block;
  final bool showTibetan;
  final bool showPhonetics;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final base = theme.textTheme.bodyLarge?.copyWith(color: onSurface);

    // Text conserva los «\n» de cada campo (estrofas, versos).
    Widget field(String fieldName, String value, TextStyle? style) => Padding(
      padding: const EdgeInsets.only(top: padding8),
      child: SelectableText(
        value,
        key: ValueKey('reader_${block.id}_$fieldName'),
        style: style,
      ),
    );

    final children = [
      if (block.heading != null)
        field(
          'heading',
          block.heading!,
          theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      if (showTibetan && block.tibetan != null)
        field(
          'tibetan',
          block.tibetan!,
          base?.copyWith(
            fontSize: 22,
            height: 1.6,
            fontFamilyFallback: kTibetanFontFallback,
          ),
        ),
      if (showPhonetics && block.phonetics != null)
        field(
          'phonetics',
          block.phonetics!,
          base?.copyWith(fontStyle: FontStyle.italic),
        ),
      if (showTranslation && block.translation != null)
        field('translation', block.translation!, base),
      if (block.instructions != null)
        field(
          'instructions',
          block.instructions!,
          theme.textTheme.bodySmall?.copyWith(
            color: onSurface.withOpacityValue(0.7),
          ),
        ),
    ];
    if (children.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: padding16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
