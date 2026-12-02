import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/models/community/sangha.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/views/community/news_list_view.dart';
import 'package:medito/views/community/teachings_calendar_view.dart';
import 'package:medito/views/community/text_reader_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_community_repository.dart';

void main() {
  group('Calendario de enseñanzas', () {
    final now = DateTime(2026, 12, 2, 9);
    const puebla = SanghaRef(id: 's-puebla', name: 'Puebla');
    const leon = SanghaRef(id: 's-leon', name: 'León');

    TeachingEvent event(
      String id,
      int day,
      SanghaRef? sangha, {
      bool cancelled = false,
    }) => TeachingEvent(
      id: id,
      title: 'Evento $id',
      startsAt: DateTime(2026, 12, day, 19),
      endsAt: DateTime(2026, 12, day, 20, 30),
      sangha: sangha,
      cancelled: cancelled,
    );

    // Pantalla alta para que el calendario y las listas quepan sin desplazar.
    void tallScreen(WidgetTester tester) {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    FakeCommunityRepository repository() => FakeCommunityRepository()
      ..features = const CommunityFeatures(sanghas: true, events: true)
      ..sanghas = const [
        Sangha(id: 's-leon', name: 'León'),
        Sangha(id: 's-puebla', name: 'Puebla'),
      ]
      ..events = [
        event('general', 2, null),
        event('puebla', 5, puebla),
        event('leon', 9, leon, cancelled: true),
      ];

    testWidgets('por defecto «Todas»: pide sin filtro y lista todo', (
      tester,
    ) async {
      tallScreen(tester);
      final repo = repository();
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => now,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();

      // Mes visible (diciembre y enero) y «Próximos» desde ahora, sin filtro.
      expect(repo.eventCalls.map((c) => c.sangha), everyElement(isNull));
      expect(
        repo.eventCalls.where(
          (c) => c.from == DateTime(2026, 12) && c.to == DateTime(2027, 2),
        ),
        hasLength(1),
      );
      expect(repo.eventCalls.where((c) => c.from == now), hasLength(1));
      final all = tester.widget<ChoiceChip>(
        find.byKey(const ValueKey('sangha_filter_all')),
      );
      expect(all.selected, isTrue);
      expect(find.byKey(const ValueKey('upcoming_general')), findsOneWidget);
      expect(find.byKey(const ValueKey('upcoming_puebla')), findsOneWidget);
      expect(find.byKey(const ValueKey('upcoming_leon')), findsOneWidget);
      // Cancelado se marca.
      expect(find.textContaining('Cancelado'), findsWidgets);
    });

    testWidgets('elegir una sangha filtra los eventos', (tester) async {
      tallScreen(tester);
      final repo = repository();
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => now,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('sangha_filter_s-puebla')));
      await tester.pumpAndSettle();

      final afterFilter = repo.eventCalls.skip(2).toList();
      expect(afterFilter, hasLength(2));
      expect(afterFilter.map((c) => c.sangha), everyElement('s-puebla'));
      final chip = tester.widget<ChoiceChip>(
        find.byKey(const ValueKey('sangha_filter_s-puebla')),
      );
      expect(chip.selected, isTrue);
      expect(find.byKey(const ValueKey('upcoming_general')), findsNothing);
      expect(find.byKey(const ValueKey('upcoming_leon')), findsNothing);

      // Volver a «Todas».
      await tester.tap(find.byKey(const ValueKey('sangha_filter_all')));
      await tester.pumpAndSettle();
      expect(repo.eventCalls.last.sangha, isNull);
    });

    testWidgets('«Próximos eventos» parte de ahora aunque se vean meses '
        'anteriores, y respeta el filtro', (tester) async {
      tallScreen(tester);
      final repo = repository();
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => now,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha_filter_s-puebla')));
      await tester.pumpAndSettle();

      // Dos meses atrás: octubre.
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(find.textContaining('octubre'), findsWidgets);
      final october = repo.eventCalls.where(
        (c) => c.from == DateTime(2026, 10),
      );
      expect(october.single.sangha, 's-puebla');
      // Octubre no tiene eventos, pero «Próximos» sigue mostrando diciembre.
      expect(find.byKey(const ValueKey('upcoming_puebla')), findsOneWidget);
      expect(find.byKey(const ValueKey('upcoming_general')), findsNothing);
      final upcomingCalls = repo.eventCalls.where((c) => c.from == now);
      expect(upcomingCalls.every((c) => !c.from.isBefore(now)), isTrue);
      expect(upcomingCalls.last.sangha, 's-puebla');
    });

    testWidgets('«Próximos eventos» se refresca al terminar el próximo '
        'evento y al regresar a la app', (tester) async {
      tallScreen(tester);
      var current = now;
      final repo = repository();
      bool isUpcoming(({DateTime from, DateTime to, String? sangha}) c) =>
          c.to.difference(c.from) == const Duration(days: 90);
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => current,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.eventCalls.where(isUpcoming), hasLength(1));
      expect(find.byKey(const ValueKey('upcoming_general')), findsOneWidget);

      // El evento general termina hoy a las 20:30.
      current = DateTime(2026, 12, 2, 20, 30);
      await tester.pump(const Duration(hours: 11, minutes: 30));
      await tester.pumpAndSettle();
      final upcomingCalls = repo.eventCalls.where(isUpcoming).toList();
      expect(upcomingCalls, hasLength(2));
      expect(upcomingCalls.last.from, current);
      expect(find.byKey(const ValueKey('upcoming_general')), findsNothing);
      expect(find.byKey(const ValueKey('upcoming_puebla')), findsOneWidget);

      ProviderScope.containerOf(
        tester.element(find.byType(TeachingsCalendarView)),
      ).read(appResumeCountProvider.notifier).markResumed();
      await tester.pumpAndSettle();
      expect(repo.eventCalls.where(isUpcoming), hasLength(3));
    });

    testWidgets('sin la bandera sanghas no hay fichas de filtro', (
      tester,
    ) async {
      final repo = repository()
        ..features = const CommunityFeatures(events: true);
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          clock: () => now,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sangha_filter_all')), findsNothing);
    });

    testWidgets('el detalle abre «Unirse en línea» fuera de la app', (
      tester,
    ) async {
      final launched = <Uri>[];
      final repo = repository()
        ..events = [
          TeachingEvent(
            id: 'online',
            title: 'Enseñanza en línea',
            startsAt: DateTime(2026, 12, 2, 19),
            endsAt: DateTime(2026, 12, 2, 20),
            onlineUrl: 'https://meet.example.org/sala',
            location: 'Centro',
          ),
        ];
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          launched: launched,
          clock: () => now,
          child: const TeachingsCalendarView(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('event_tile_online')).first);
      await tester.pumpAndSettle();
      expect(find.text('General'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('event_join_online')));
      await tester.pumpAndSettle();
      expect(launched, [Uri.parse('https://meet.example.org/sala')]);
    });
  });

  group('Comunicados', () {
    NewsItem news(String id) => NewsItem(
      id: id,
      title: 'Comunicado $id',
      body: '**Hola**',
      publishedAt: DateTime(2026, 12, 1),
    );

    testWidgets('«Cargar más» manda el cursor tal cual', (tester) async {
      const cursor = '2026-12-01 18:30:00.123456+00|9f3c';
      final repo = FakeCommunityRepository()
        ..newsPages = {
          null: NewsPage(results: [news('1'), news('2')], nextCursor: cursor),
          cursor: NewsPage(results: [news('3')]),
        };
      await tester.pumpWidget(
        await communityTestApp(repository: repo, child: const NewsListView()),
      );
      await tester.pumpAndSettle();
      expect(repo.newsCalls.single.cursor, isNull);
      expect(find.byKey(const ValueKey('news_tile_3')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('news_load_more')));
      await tester.pumpAndSettle();

      expect(repo.newsCalls.last.cursor, cursor);
      expect(find.byKey(const ValueKey('news_tile_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('news_tile_3')), findsOneWidget);
      // Sin más páginas desaparece el botón.
      expect(find.byKey(const ValueKey('news_load_more')), findsNothing);
    });

    testWidgets('se puede jalar para refrescar aunque no haya comunicados', (
      tester,
    ) async {
      final repo = FakeCommunityRepository();
      await tester.pumpWidget(
        await communityTestApp(repository: repo, child: const NewsListView()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Todavía no hay comunicados.'), findsOneWidget);
      expect(repo.newsCalls, hasLength(1));

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(repo.newsCalls, hasLength(2));
    });

    testWidgets('el detalle muestra el Markdown', (tester) async {
      final repo = FakeCommunityRepository()
        ..newsPages = {
          null: NewsPage(results: [news('1')]),
        };
      await tester.pumpWidget(
        await communityTestApp(repository: repo, child: const NewsListView()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('news_tile_1')));
      await tester.pumpAndSettle();
      expect(find.text('Hola', findRichText: true), findsOneWidget);
      expect(find.text('**Hola**'), findsNothing);
    });
  });

  group('Lector de textos', () {
    const dedication =
        'Por este mérito\nque todos los seres\n\nalcancen la paz';
    const sample = TextDetail(
      id: 't1',
      title: 'Dedicatoria',
      body: 'Intro breve',
      blocks: [
        TextBlock(id: 'b1', heading: 'Estrofa', translation: dedication),
        TextBlock(
          id: 'b2',
          tibetan: 'ཨོཾ་མ་ཎི་པདྨེ་ཧཱུྃ',
          translation: 'Texto de prueba',
        ),
      ],
    );

    testWidgets('oculta el interruptor de un campo que ningún bloque trae y '
        'conserva los saltos de línea', (tester) async {
      final repo = FakeCommunityRepository()..textDetails = {'t1': sample};
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          child: const TextReaderView(textId: 't1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('reader_toggle_tibetan')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reader_toggle_translation')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reader_toggle_phonetics')),
        findsNothing,
      );
      expect(find.text(dedication), findsOneWidget);
    });

    testWidgets('apagar «Tibetano» oculta ese campo y se recuerda', (
      tester,
    ) async {
      final repo = FakeCommunityRepository()..textDetails = {'t1': sample};
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          child: const TextReaderView(textId: 't1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reader_b2_tibetan')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reader_toggle_tibetan')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('reader_b2_tibetan')), findsNothing);
      expect(
        find.byKey(const ValueKey('reader_b2_translation')),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(SharedPreferenceConstants.communityReaderShowTibetan),
        isFalse,
      );
    });

    testWidgets('la preferencia guardada se aplica al abrir', (tester) async {
      final repo = FakeCommunityRepository()..textDetails = {'t1': sample};
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          prefs: {
            SharedPreferenceConstants.communityReaderShowTranslation: false,
          },
          child: const TextReaderView(textId: 't1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(dedication), findsNothing);
      expect(find.byKey(const ValueKey('reader_b1_heading')), findsOneWidget);
    });

    testWidgets('«Imprimir» manda las opciones elegidas y abre el enlace', (
      tester,
    ) async {
      final launched = <Uri>[];
      const full = TextDetail(
        id: 'sadhana',
        title: 'Sadhana de prueba (sintética)',
        blocks: [
          TextBlock(
            id: 'b1',
            tibetan: 'ཨོཾ་མ་ཎི་པདྨེ་ཧཱུྃ',
            phonetics: 'om mani peme hung',
            translation: 'Texto de prueba',
          ),
        ],
      );
      final repo = FakeCommunityRepository()
        ..textDetails = {'sadhana': full}
        ..printUri = Uri.parse('http://192.168.100.6:8814/medito/print/x.y');
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          launched: launched,
          child: const TextReaderView(textId: 'sadhana'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('reader_print')));
      await tester.pumpAndSettle();

      SwitchListTile switchOf(String key) =>
          tester.widget<SwitchListTile>(find.byKey(ValueKey(key)));
      expect(switchOf('print_phonetics').value, isTrue);
      expect(switchOf('print_tibetan').value, isTrue);
      expect(switchOf('print_translation').value, isTrue);

      await tester.tap(find.byKey(const ValueKey('print_phonetics')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('print_translation')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('print_open')));
      await tester.pumpAndSettle();

      expect(repo.printCalls.single.id, 'sadhana');
      expect(
        repo.printCalls.single.options,
        const PrintOptions(phonetics: false, tibetan: true, translation: false),
      );
      expect(launched, [repo.printUri]);
      // La hoja se cierra al abrir el enlace.
      expect(find.byKey(const ValueKey('print_open')), findsNothing);
    });

    testWidgets('en la hoja solo aparecen los campos que el texto tiene', (
      tester,
    ) async {
      final repo = FakeCommunityRepository()..textDetails = {'t1': sample};
      await tester.pumpWidget(
        await communityTestApp(
          repository: repo,
          child: const TextReaderView(textId: 't1'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reader_print')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('print_phonetics')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('print_open')));
      await tester.pumpAndSettle();
      expect(
        repo.printCalls.single.options,
        const PrintOptions(phonetics: false, tibetan: true, translation: true),
      );
    });
  });
}
