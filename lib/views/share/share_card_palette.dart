import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';

class ShareCardPalette {
  const ShareCardPalette({
    required this.name,
    required this.gradient,
    required this.foreground,
    required this.secondary,
    required this.lineColor,
  });

  final String name;
  final List<Color> gradient;
  final Color foreground;
  final Color secondary;
  final Color lineColor;

  static const stops = <double>[0.0, 0.55, 1.0];

  LinearGradient get background => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradient,
    stops: stops,
  );

  String label(AppLocalizations l10n) => switch (name) {
    'Midnight' => l10n.shareQuoteMidnight,
    'Indigo' => l10n.shareQuoteIndigo,
    'Ocean' => l10n.shareQuoteOcean,
    'Forest' => l10n.shareQuoteForest,
    'Sunset' => l10n.shareQuoteSunset,
    'Rose' => l10n.shareQuoteRose,
    'Cream' => l10n.shareQuoteCream,
    _ => l10n.shareQuoteSlate,
  };
}

const defaultShareCardPalette = ShareCardPalette(
  name: 'Midnight',
  gradient: [Color(0xFF1E1040), Color(0xFF0E1028), Color(0xFF080810)],
  foreground: Colors.white,
  secondary: Color(0xCCFFFFFF),
  lineColor: Colors.white,
);

const shareCardPalettes = <ShareCardPalette>[
  defaultShareCardPalette,
  ShareCardPalette(
    name: 'Indigo',
    gradient: [Color(0xFF1B2A6B), Color(0xFF111A45), Color(0xFF06091F)],
    foreground: Colors.white,
    secondary: Color(0xCCFFFFFF),
    lineColor: Colors.white,
  ),
  ShareCardPalette(
    name: 'Ocean',
    gradient: [Color(0xFF0F5C6E), Color(0xFF0A3A52), Color(0xFF06192C)],
    foreground: Colors.white,
    secondary: Color(0xCCFFFFFF),
    lineColor: Colors.white,
  ),
  ShareCardPalette(
    name: 'Forest',
    gradient: [Color(0xFF1F4D3A), Color(0xFF143226), Color(0xFF07150F)],
    foreground: Colors.white,
    secondary: Color(0xCCFFFFFF),
    lineColor: Colors.white,
  ),
  ShareCardPalette(
    name: 'Sunset',
    gradient: [Color(0xFFE76A5C), Color(0xFFB04A6E), Color(0xFF5B2A57)],
    foreground: Colors.white,
    secondary: Color(0xE6FFFFFF),
    lineColor: Colors.white,
  ),
  ShareCardPalette(
    name: 'Rose',
    gradient: [Color(0xFFF6CFD8), Color(0xFFE4A9B8), Color(0xFFB87592)],
    foreground: Color(0xFF3A1E2A),
    secondary: Color(0xCC3A1E2A),
    lineColor: Color(0xFF3A1E2A),
  ),
  ShareCardPalette(
    name: 'Cream',
    gradient: [Color(0xFFFBF3E4), Color(0xFFEFE0C4), Color(0xFFD9C29A)],
    foreground: Color(0xFF2C2418),
    secondary: Color(0xCC2C2418),
    lineColor: Color(0xFF2C2418),
  ),
  ShareCardPalette(
    name: 'Slate',
    gradient: [Color(0xFF3A3A42), Color(0xFF24242B), Color(0xFF0F0F14)],
    foreground: Colors.white,
    secondary: Color(0xCCFFFFFF),
    lineColor: Colors.white,
  ),
];

const _ocean = ShareCardPalette(
  name: 'Ocean',
  gradient: [Color(0xFF0F5C6E), Color(0xFF0A3A52), Color(0xFF06192C)],
  foreground: Colors.white,
  secondary: Color(0xE6FFFFFF),
  lineColor: Colors.white,
);

const _sunset = ShareCardPalette(
  name: 'Sunset',
  gradient: [Color(0xFFF7AB96), Color(0xFFF39CA0), Color(0xFFD992B4)],
  foreground: Color(0xFF271325),
  secondary: Color(0xE6271325),
  lineColor: Color(0xFF271325),
);

const _rose = ShareCardPalette(
  name: 'Rose',
  gradient: [Color(0xFFF6CFD8), Color(0xFFE4A9B8), Color(0xFFD19AB2)],
  foreground: Color(0xFF301521),
  secondary: Color(0xE6301521),
  lineColor: Color(0xFF301521),
);

final socialCardPalettes = List<ShareCardPalette>.unmodifiable([
  for (final palette in shareCardPalettes)
    switch (palette.name) {
      'Ocean' => _ocean,
      'Sunset' => _sunset,
      'Rose' => _rose,
      _ => palette,
    },
]);

class ShareFlowLinesPainter extends CustomPainter {
  const ShareFlowLinesPainter({
    required this.seed,
    required this.color,
    this.opacity = 1,
  });

  final int seed;
  final Color color;
  final double opacity;

  double _fieldAngle(double x, double y, double freq, double baseAngle) {
    return baseAngle +
        math.sin(x * freq) * 1.2 +
        math.cos(y * freq * 0.7) * 0.8 +
        math.sin((x + y) * freq * 0.5) * 0.5;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity < 1) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }
    final rng = math.Random(seed);

    // La semilla define la dirección y la curvatura.
    final baseAngle = rng.nextDouble() * math.pi * 2;
    final freq = 0.004 + rng.nextDouble() * 0.004;
    final stepLen = 3.5 + rng.nextDouble() * 2.0;
    const lineCount = 140;
    const stepsPerLine = 180;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (int i = 0; i < lineCount; i++) {
      // Las líneas también pueden empezar fuera de la tarjeta.
      double x = rng.nextDouble() * size.width * 1.6 - size.width * 0.3;
      double y = rng.nextDouble() * size.height * 1.6 - size.height * 0.3;

      // Varía el grosor y la opacidad de cada línea.
      final opacity = 0.04 + rng.nextDouble() * 0.07;
      final strokeWidth = 0.4 + rng.nextDouble() * 0.9;

      paint
        ..color = color.withValues(alpha: opacity)
        ..strokeWidth = strokeWidth;

      final path = Path()..moveTo(x, y);

      for (int s = 0; s < stepsPerLine; s++) {
        final angle = _fieldAngle(x, y, freq, baseAngle);
        x += math.cos(angle) * stepLen;
        y += math.sin(angle) * stepLen;
        path.lineTo(x, y);

        if (x < -40 || x > size.width + 40 || y < -40 || y > size.height + 40) {
          break;
        }
      }

      canvas.drawPath(path, paint);
    }
    if (opacity < 1) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShareFlowLinesPainter old) =>
      old.seed != seed || old.color != color || old.opacity != opacity;
}
