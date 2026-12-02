import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/views/community/news_detail_view.dart';
import 'package:medito/views/community/news_list_view.dart';
import 'package:medito/views/community/widgets/safe_markdown.dart';

import 'fake_community_repository.dart';

void main() {
  final base = DateTime(2026, 12, 2, 10);
  late DateTime now;

  setUp(() => now = base);

  NewsItem news(String id, {DateTime? expiresAt, String body = 'Hola'}) =>
      NewsItem(
        id: id,
        title: 'Comunicado $id',
        body: body,
        publishedAt: DateTime(2026, 12, 1),
        expiresAt: expiresAt,
      );

  test('NewsItem lee expiresAt', () {
    final item = NewsItem.tryParse({
      'id': 'n1',
      'title': 'Aviso',
      'body': '',
      'publishedAt': '2026-12-01T10:00:00Z',
      'expiresAt': '2026-12-03T10:00:00Z',
    })!;
    expect(item.expiresAt, DateTime.utc(2026, 12, 3, 10).toLocal());
    expect(item.isExpiredAt(DateTime.utc(2026, 12, 3, 9)), isFalse);
    expect(item.isExpiredAt(DateTime.utc(2026, 12, 3, 10)), isTrue);
  });

  group('Vencimiento de comunicados', () {
    testWidgets('la lista oculta lo vencido y lo que vence con la pantalla '
        'abierta', (tester) async {
      final repo = FakeCommunityRepository()
        ..newsPages = {
          null: NewsPage(
            results: [
              news('viejo', expiresAt: base.subtract(const Duration(hours: 1))),
              news('pronto', expiresAt: base.add(const Duration(minutes: 5))),
              news('fijo'),
            ],
          ),
        };
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => now,
          child: const NewsListView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('news_tile_viejo')), findsNothing);
      expect(find.byKey(const ValueKey('news_tile_pronto')), findsOneWidget);
      expect(find.byKey(const ValueKey('news_tile_fijo')), findsOneWidget);

      now = base.add(const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 5));
      expect(find.byKey(const ValueKey('news_tile_pronto')), findsNothing);
      expect(find.byKey(const ValueKey('news_tile_fijo')), findsOneWidget);
    });

    testWidgets('el detalle abierto cambia a «Este comunicado ya venció.» al '
        'vencer', (tester) async {
      final item = news('n1', expiresAt: base.add(const Duration(minutes: 1)));
      await tester.pumpWidget(
        await communityTestApp(
          repository: FakeCommunityRepository(),
          clock: () => now,
          child: NewsDetailView(item: item),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('news_body')), findsOneWidget);
      expect(find.byKey(const ValueKey('news_expired')), findsNothing);

      now = base.add(const Duration(minutes: 1));
      await tester.pump(const Duration(minutes: 1));
      expect(find.byKey(const ValueKey('news_body')), findsNothing);
      expect(find.text('Este comunicado ya venció.'), findsOneWidget);
    });

    testWidgets('al regresar a la app se vuelve a revisar el vencimiento', (
      tester,
    ) async {
      final item = news('n1', expiresAt: base.add(const Duration(hours: 1)));
      await tester.pumpWidget(
        await communityTestApp(
          repository: FakeCommunityRepository(),
          clock: () => now,
          child: NewsDetailView(item: item),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('news_body')), findsOneWidget);

      // En segundo plano el temporizador no corrió, pero el reloj avanzó.
      now = base.add(const Duration(hours: 2));
      ProviderScope.containerOf(
        tester.element(find.byType(NewsDetailView)),
      ).read(appResumeCountProvider.notifier).markResumed();
      await tester.pump();
      expect(find.byKey(const ValueKey('news_expired')), findsOneWidget);
    });
  });

  group('Markdown de comunicados', () {
    const body =
        'Antes\n\n'
        '![logo de la sangha](https://tracker.example.org/pixel.png)\n\n'
        '![](file:///etc/hosts)\n\n'
        '![recurso](assets/images/logo.png)\n\n'
        '[seguro](https://casatibet.example.org/retiro) '
        '[inseguro](http://casatibet.example.org/retiro)';

    testWidgets('no carga ninguna imagen; muestra el texto alternativo', (
      tester,
    ) async {
      await tester.pumpWidget(
        await communityTestApp(
          repository: FakeCommunityRepository(),
          clock: () => now,
          child: NewsDetailView(item: news('n1', body: body)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.text('logo de la sangha'), findsOneWidget);
      expect(find.text('recurso'), findsOneWidget);
    });

    testWidgets('los enlaces se abren solo si son https', (tester) async {
      final launched = <Uri>[];
      await tester.pumpWidget(
        await communityTestApp(
          repository: FakeCommunityRepository(),
          launched: launched,
          clock: () => now,
          child: NewsDetailView(item: news('n1', body: body)),
        ),
      );
      await tester.pumpAndSettle();
      expect(launched, isEmpty);

      final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      markdown.onTapLink!(
        'inseguro',
        'http://casatibet.example.org/retiro',
        '',
      );
      markdown.onTapLink!('archivo', 'file:///etc/hosts', '');
      markdown.onTapLink!('js', 'javascript:alert(1)', '');
      await tester.pumpAndSettle();
      expect(launched, isEmpty);

      markdown.onTapLink!('seguro', 'https://casatibet.example.org/retiro', '');
      await tester.pumpAndSettle();
      expect(launched, [Uri.parse('https://casatibet.example.org/retiro')]);
    });

    test('safeLinkUri solo acepta https con servidor', () {
      expect(safeLinkUri('https://a.example/b'), isNotNull);
      expect(safeLinkUri('http://a.example/b'), isNull);
      expect(safeLinkUri('https:///sin-servidor'), isNull);
      expect(safeLinkUri('mailto:a@b.c'), isNull);
      expect(safeLinkUri(null), isNull);
    });
  });
}
