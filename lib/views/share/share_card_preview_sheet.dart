import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/services/share/share_account.dart';
import 'package:medito/services/share/share_card_service.dart';

import 'share_card.dart';
import 'share_card_palette.dart';

class ShareCardPreviewSheet extends StatefulWidget {
  const ShareCardPreviewSheet({
    super.key,
    required this.data,
    this.account,
    this.isCurrentAccount,
    this.accountActive,
  });

  final ShareCardData data;
  final ShareAccount? account;
  final bool Function()? isCurrentAccount;
  final ValueListenable<bool>? accountActive;

  static Future<void> show(
    BuildContext context, {
    required ShareCardData data,
    ShareAccount? account,
    bool Function()? isCurrentAccount,
    ValueListenable<bool>? accountActive,
  }) async {
    final owner = account ?? ShareAccount();
    if (!context.mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        !owner.isCurrent ||
        isCurrentAccount?.call() == false ||
        accountActive?.value == false) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => ShareCardPreviewSheet(
        data: data,
        account: owner,
        isCurrentAccount: isCurrentAccount,
        accountActive: accountActive,
      ),
    );
  }

  @override
  State<ShareCardPreviewSheet> createState() => _ShareCardPreviewSheetState();
}

class _ShareCardPreviewSheetState extends State<ShareCardPreviewSheet> {
  final _boundaryKey = GlobalKey();
  final _buttonKey = GlobalKey();
  late final _account = widget.account ?? ShareAccount();
  StreamSubscription<void>? _accountChanges;
  ShareCardFormat _format = ShareCardFormat.story;
  ShareCardPalette _palette = defaultShareCardPalette;
  bool _showName = true;
  bool _sharing = false;

  bool get _isCurrentAccount =>
      _account.isCurrent &&
      widget.isCurrentAccount?.call() != false &&
      widget.accountActive?.value != false;

  @override
  void initState() {
    super.initState();
    _accountChanges = _account.changes.listen((_) => _closeIfInvalid());
    widget.accountActive?.addListener(_scheduleAccountCheck);
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeIfInvalid());
  }

  @override
  void dispose() {
    widget.accountActive?.removeListener(_scheduleAccountCheck);
    unawaited(_accountChanges?.cancel());
    super.dispose();
  }

  void _scheduleAccountCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeIfInvalid());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _closeIfInvalid() {
    if (!mounted || _isCurrentAccount) return;
    final route = ModalRoute.of(context);
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  Future<void> _share() async {
    if (!_isCurrentAccount) {
      _closeIfInvalid();
      return;
    }
    bool canShare() =>
        mounted &&
        _isCurrentAccount &&
        ModalRoute.of(context)?.isCurrent == true;
    if (!canShare()) return;

    setState(() => _sharing = true);
    try {
      await ShareCardService(canShare: canShare).shareCard(
        boundaryKey: _boundaryKey,
        fileStem: widget.data.fileStem,
        origin: shareButtonOrigin(_buttonKey),
      );
    } catch (_) {
      if (canShare()) _showError();
    } finally {
      if (mounted) setState(() => _sharing = false);
      _closeIfInvalid();
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.shareUnavailable)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCurrentAccount) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.94,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: (constraints.maxHeight - 208).clamp(150, 640),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RepaintBoundary(
                      key: _boundaryKey,
                      child: ShareCard(
                        data: widget.data,
                        format: _format,
                        showMeditationName: _showName,
                        palette: _palette,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    SegmentedButton<ShareCardFormat>(
                      segments: [
                        ButtonSegment(
                          value: ShareCardFormat.story,
                          label: Text(l10n.shareStory),
                        ),
                        ButtonSegment(
                          value: ShareCardFormat.square,
                          label: Text(l10n.shareSquare),
                        ),
                      ],
                      selected: {_format},
                      onSelectionChanged: _sharing
                          ? null
                          : (selection) =>
                                setState(() => _format = selection.single),
                    ),
                    PopupMenuButton<ShareCardPalette>(
                      tooltip: l10n.shareQuoteBackground(_palette.label(l10n)),
                      enabled: !_sharing,
                      initialValue: _palette,
                      icon: const Icon(Icons.palette_outlined),
                      onSelected: (palette) =>
                          setState(() => _palette = palette),
                      itemBuilder: (_) => [
                        for (final palette in socialCardPalettes)
                          PopupMenuItem(
                            value: palette,
                            child: Text(palette.label(l10n)),
                          ),
                      ],
                    ),
                  ],
                ),
                if (widget.data.meditationName?.trim().isNotEmpty ?? false)
                  SwitchListTile(
                    title: Text(l10n.shareShowMeditationName),
                    contentPadding: EdgeInsets.zero,
                    value: _showName,
                    onChanged: _sharing
                        ? null
                        : (value) => setState(() => _showName = value),
                  ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  key: _buttonKey,
                  onPressed: _sharing ? null : _share,
                  icon: _sharing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share_outlined),
                  label: Text(l10n.share),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
