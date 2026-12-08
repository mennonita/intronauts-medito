import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/strings/asset_constants.dart';
import 'package:medito/constants/styles/widget_styles.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';

import 'share_card_palette.dart';

enum ShareCardFormat {
  story(640),
  square(360);

  const ShareCardFormat(this.height);
  final double height;
  static const double width = 360;
}

class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.data,
    this.format = ShareCardFormat.story,
    this.showMeditationName = true,
    this.palette = defaultShareCardPalette,
  });

  final ShareCardData data;
  final ShareCardFormat format;
  final bool showMeditationName;
  final ShareCardPalette palette;

  static const lineOpacity = 0.10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final copy = shareCardCopy(data, l10n);
    final name = showMeditationName ? data.meditationName?.trim() : null;
    final primary = TextStyle(
      fontFamily: googleSans,
      color: palette.foreground,
      fontSize: 27,
      fontWeight: FontWeight.w600,
      height: 1.12,
    );
    final secondary = primary.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: palette.secondary,
    );

    final number = copy.number;
    final approx =
        data is RecapCard &&
        (data as RecapCard).minutesQuality == MinutesQuality.approx;
    final digits = approx ? '${(data as RecapCard).minutes}' : number;
    final headline = copy.headline;
    final index = digits == null ? -1 : headline.indexOf(digits);

    return SizedBox(
      width: ShareCardFormat.width,
      height: format.height,
      child: ClipRect(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: palette.background),
          child: CustomPaint(
            painter: ShareFlowLinesPainter(
              seed: 19,
              color: palette.lineColor,
              opacity: lineOpacity,
            ),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (copy.heading case final heading?)
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: secondary,
                    ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: ShareCardFormat.width - 52,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (index < 0)
                                Text(
                                  headline,
                                  textAlign: TextAlign.center,
                                  textScaler: TextScaler.noScaling,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: primary.copyWith(fontSize: 36),
                                )
                              else
                                Text.rich(
                                  TextSpan(
                                    style: primary,
                                    children: [
                                      TextSpan(
                                        text: headline.substring(0, index),
                                      ),
                                      TextSpan(
                                        text: number,
                                        style: primary.copyWith(
                                          fontSize: approx ? 38 : 52,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(
                                        text: headline.substring(
                                          index + digits!.length,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  textScaler: TextScaler.noScaling,
                                ),
                              for (final detail in copy.details)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    detail,
                                    textAlign: TextAlign.center,
                                    textScaler: TextScaler.noScaling,
                                    style: secondary,
                                  ),
                                ),
                              if (name != null && name.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text(
                                    name,
                                    textAlign: TextAlign.center,
                                    textScaler: TextScaler.noScaling,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: secondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        AssetConstants.icLogo,
                        height: 26,
                        colorFilter: ColorFilter.mode(
                          palette.foreground,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        brandCopy(l10n.shareBrand),
                        textScaler: TextScaler.noScaling,
                        style: secondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
