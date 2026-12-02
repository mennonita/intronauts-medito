import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/views/share/share_card.dart';
import 'package:medito/views/share/share_card_palette.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

Color _gradientAt(ShareCardPalette palette, double position) {
  final stops = ShareCardPalette.stops;
  final index = position <= stops[1] ? 0 : 1;
  final fraction =
      (position - stops[index]) / (stops[index + 1] - stops[index]);
  return Color.lerp(
    palette.gradient[index],
    palette.gradient[index + 1],
    fraction,
  )!;
}

void main() {
  for (final palette in socialCardPalettes) {
    for (final format in ShareCardFormat.values) {
      test('${palette.name} / ${format.name} cumple WCAG 4.5:1', () {
        const width = ShareCardFormat.width;
        final height = format.height;
        final positions = [
          ...ShareCardPalette.stops,
          // Proyección sobre la diagonal del lienzo para las zonas de texto.
          for (final y in [.05, .12, .25, .40, .55, .70, .85, .94])
            for (final x in [.08, .25, .5, .75, .92])
              (x * width * width + y * height * height) /
                  (width * width + height * height),
        ];
        for (final position in positions) {
          final gradient = _gradientAt(palette, position);
          for (final opacity in [0.0, ShareCard.lineOpacity]) {
            // El pintor agrupa las líneas en una capa con este alfa máximo.
            final background = Color.alphaBlend(
              palette.lineColor.withValues(alpha: opacity),
              gradient,
            );
            for (final foreground in [palette.foreground, palette.secondary]) {
              expect(
                _contrast(Color.alphaBlend(foreground, background), background),
                greaterThanOrEqualTo(4.5),
                reason: 'gradiente $position, opacidad $opacity',
              );
            }
          }
        }
      });
    }
  }
}
