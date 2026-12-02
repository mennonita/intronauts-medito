import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/utils/logger.dart';

Future<void> showPrintSheet(BuildContext context, TextDetail text) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => PrintSheet(text: text),
  );
}

/// Opciones para imprimir: pide al servidor un enlace firmado con lo elegido
/// y lo abre en el navegador, donde se imprime o se guarda como PDF.
class PrintSheet extends ConsumerStatefulWidget {
  const PrintSheet({super.key, required this.text});

  final TextDetail text;

  @override
  ConsumerState<PrintSheet> createState() => _PrintSheetState();
}

class _PrintSheetState extends ConsumerState<PrintSheet> {
  late bool _phonetics = widget.text.hasPhonetics;
  late bool _tibetan = widget.text.hasTibetan;
  late bool _translation = widget.text.hasTranslation;
  bool _busy = false;
  bool _failed = false;

  Future<void> _open() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final text = widget.text;
    final options = PrintOptions(
      phonetics: text.hasPhonetics && _phonetics,
      tibetan: text.hasTibetan && _tibetan,
      translation: text.hasTranslation && _translation,
    );
    var opened = false;
    try {
      final uri = await ref
          .read(communityRepositoryProvider)
          .createPrintLink(text.id, options);
      opened = await ref.read(externalUrlLauncherProvider)(uri);
    } catch (e) {
      AppLogger.w('COMMUNITY', 'Print link failed: $e');
    }
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final text = widget.text;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(padding16, 0, padding16, padding16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.communityPrint, style: theme.textTheme.titleLarge),
            const SizedBox(height: padding8),
            Text(l10n.communityPrintHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: padding8),
            if (text.hasPhonetics)
              SwitchListTile(
                key: const ValueKey('print_phonetics'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.communityIncludePhonetics),
                value: _phonetics,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _phonetics = value),
              ),
            if (text.hasTibetan)
              SwitchListTile(
                key: const ValueKey('print_tibetan'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.communityIncludeTibetan),
                value: _tibetan,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _tibetan = value),
              ),
            if (text.hasTranslation)
              SwitchListTile(
                key: const ValueKey('print_translation'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.communityIncludeTranslation),
                value: _translation,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _translation = value),
              ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: padding8),
                child: Text(
                  l10n.communityPrintError,
                  key: const ValueKey('print_error'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: padding16),
            FilledButton.icon(
              key: const ValueKey('print_open'),
              onPressed: _busy ? null : _open,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print_outlined),
              label: Text(l10n.communityPrintOpen),
            ),
          ],
        ),
      ),
    );
  }
}
