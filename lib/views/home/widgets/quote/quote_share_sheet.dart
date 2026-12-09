import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/colors/color_constants.dart';
import 'package:medito/constants/strings/analytics_event_constants.dart';
import 'package:medito/constants/strings/asset_constants.dart';
import 'package:medito/constants/styles/widget_styles.dart';
import 'package:medito/models/home/home_model.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/views/player/widgets/bottom_actions/single_back_action_bar.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/services/share/share_card_service.dart';
import 'package:medito/views/share/share_card_palette.dart';

class QuoteShareScreen extends ConsumerStatefulWidget {
  const QuoteShareScreen({super.key, required this.data});

  final HomeQuoteModel data;

  @override
  ConsumerState<QuoteShareScreen> createState() => _QuoteShareScreenState();
}

class _QuoteShareScreenState extends ConsumerState<QuoteShareScreen> {
  final _repaintKey = GlobalKey();
  final _shareButtonKey = GlobalKey();
  bool _sharing = false;
  int _paletteIndex = 0;

  Future<void> _share() async {
    setState(() => _sharing = true);
    // Registra la intención antes de abrir el menú del sistema.
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(name: AnalyticsEventConstants.quoteShared),
    );
    try {
      await shareCard(
        boundaryKey: _repaintKey,
        fileStem: '${brandFileSlug()}_quote',
        origin: shareButtonOrigin(_shareButtonKey),
      );
    } catch (_) {
      if (mounted) _showShareError();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _showShareError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.shareUnavailable)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = shareCardPalettes[_paletteIndex];
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      bottomNavigationBar: SingleBackButtonActionBar(
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: AdaptivePageBody(
        maxWidth: 488,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: RepaintBoundary(
                      key: _repaintKey,
                      child: _ShareCard(data: widget.data, palette: palette),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _PalettePicker(
                  palettes: shareCardPalettes,
                  selectedIndex: _paletteIndex,
                  onSelected: (i) => setState(() => _paletteIndex = i),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: _shareButtonKey,
                    onPressed: _sharing ? null : _share,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.brandAccent,
                      foregroundColor: context.onBrandAccent,
                      padding: const EdgeInsets.symmetric(vertical: padding16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _sharing
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.onBrandAccent,
                            ),
                          )
                        : Text(
                            AppLocalizations.of(context)!.share,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PalettePicker extends StatelessWidget {
  const _PalettePicker({
    required this.palettes,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ShareCardPalette> palettes;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: palettes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final palette = palettes[i];
          final isSelected = i == selectedIndex;
          return _PaletteSwatch(
            palette: palette,
            selected: isSelected,
            ringColor: onSurface,
            onTap: () => onSelected(i),
          );
        },
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.palette,
    required this.selected,
    required this.ringColor,
    required this.onTap,
  });

  final ShareCardPalette palette;
  final bool selected;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(
        context,
      )!.shareQuoteBackground(palette.label(AppLocalizations.of(context)!)),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: palette.background,
            border: Border.all(
              color: selected ? ringColor : ringColor.withValues(alpha: 0.15),
              width: selected ? 2.5 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: ringColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.data, required this.palette});

  final HomeQuoteModel data;
  final ShareCardPalette palette;

  @override
  Widget build(BuildContext context) {
    final seed = data.id.hashCode;
    return AspectRatio(
      aspectRatio: 1.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(gradient: palette.background),
          child: CustomPaint(
            painter: ShareFlowLinesPainter(
              seed: seed,
              color: palette.lineColor,
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(
                        AssetConstants.icLogo,
                        height: 36,
                        colorFilter: ColorFilter.mode(
                          palette.foreground,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        brandCopy(AppLocalizations.of(context)!.shareBrand),
                        style: TextStyle(
                          fontSize: 14,
                          color: palette.secondary,
                          letterSpacing: 0.5,
                          fontFamily: googleSans,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    data.quote,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.55,
                      color: palette.foreground,
                      fontWeight: FontWeight.w300,
                      fontStyle: FontStyle.italic,
                      fontFamily: googleSans,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppLocalizations.of(
                      context,
                    )!.shareQuoteAttribution(data.author),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: palette.secondary,
                      fontWeight: FontWeight.w400,
                      fontFamily: googleSans,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
