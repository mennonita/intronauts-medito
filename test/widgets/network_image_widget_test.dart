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
}
