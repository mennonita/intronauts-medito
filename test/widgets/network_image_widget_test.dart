import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/widgets/network_image_widget.dart';

void main() {
  testWidgets('sin portada muestra el reemplazo del tema y no una foto negra', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            height: 120,
            child: NetworkImageWidget(url: '', shouldCache: true),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('network_image_placeholder')),
      findsOneWidget,
    );
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.self_improvement), findsOneWidget);
  });

  testWidgets('el reemplazo oscuro ignora el tema claro', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: const CoverPlaceholder(dark: true, width: 100, height: 100),
      ),
    );
    final icon = tester.widget<Icon>(find.byIcon(Icons.self_improvement));
    expect(icon.color, Colors.white.withValues(alpha: 0.35));
  });
}
