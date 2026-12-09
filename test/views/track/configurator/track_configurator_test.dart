import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/views/player/player_view.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/track/track_view.dart';

import 'configurator_test_support.dart';

const _pausesKey = 'track_part_pauses_signed-in_practice';
const _soundKey = SharedPreferenceConstants.bgSound;
const _screen = TrackView(trackId: 'practice');

void main() {
  setUpAll(setupConfiguratorTest);

  testWidgets(
    'muestra el total real y permite ajustar y restablecer las pausas',
    (tester) async {
      final repository = ConfiguratorTestRepository({'practice': practice});
      final prefs = MemoryPrefs({});
      await tester.pumpWidget(
        configuratorTestApp(
          home: _screen,
          repository: repository,
          player: ConfiguratorTestPlayer(),
          prefs: prefs,
        ),
      );
      await tester.pump();

      expect(find.text('Configura tu práctica'), findsOneWidget);
      expect(find.text('Duración total'), findsOneWidget);
      expect(find.text('Pausas entre la voz'), findsOneWidget);
      expect(find.text('Después de "Respira"'), findsOneWidget);
      expect(find.text('Después de "Escucha"'), findsOneWidget);
      expect(find.text('Después de "Vuelve"'), findsNothing);
      expect(find.byIcon(Icons.timer_sharp), findsNothing);
      final slider = find.byType(Slider);
      expect(tester.widget<Slider>(slider).divisions, isNull);
      expect(tester.widget<Slider>(slider).min, 125);
      expect(tester.widget<Slider>(slider).value, 145);
      expect(find.text('2:25'), findsOneWidget);

      tester.widget<Slider>(slider).onChanged!(157);
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, 155);
      expect(find.text('0:10'), findsOneWidget);
      expect(find.text('0:20'), findsOneWidget);

      final add = find.byTooltip('Aumenta la pausa').first;
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, 170);
      expect(find.text('0:25'), findsOneWidget);
      final remove = find.byTooltip('Reduce la pausa').first;
      await tester.tap(remove);
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, 155);

      await tester.tap(find.text('Restablecer'));
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, 145);
      expect(find.text('0:05'), findsOneWidget);
      // El dispositivo guarda las pausas de cada práctica.
      expect(jsonDecode(prefs.getString(_pausesKey)!), {
        'partIds': ['first', 'second', 'last'],
        'pausesMs': [5000, 15000],
      });
    },
  );

  testWidgets('el extremo del control usa todo el tiempo disponible', (
    tester,
  ) async {
    final track = practice.copyWith(
      parts: [
        for (var index = 0; index < 4; index++)
          TrackPart(
            id: 'part-$index',
            title: 'Parte $index',
            durationMs: 1000000,
            defaultPauseAfterMs: 600000,
          ),
        const TrackPart(
          id: 'last',
          title: 'Vuelve',
          durationMs: 1392000,
          defaultPauseAfterMs: 0,
        ),
      ],
    );
    await tester.pumpWidget(
      configuratorTestApp(
        home: _screen,
        repository: ConfiguratorTestRepository({'practice': track}),
        player: ConfiguratorTestPlayer(),
      ),
    );
    await tester.pump();
    final slider = find.byType(Slider);
    final initial = tester.widget<Slider>(slider);
    expect(initial.min, 5392);
    expect(initial.max, 7200);
    expect(initial.value, 7197);
    expect(find.text('7:30'), findsNWidgets(3));
    expect(find.text('7:35'), findsOneWidget);

    initial.onChanged!(7199);
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 7192);

    await tester.ensureVisible(slider);
    await tester.tapAt(tester.getRect(slider).centerRight - const Offset(2, 0));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 7200);
    expect(find.text('120:00'), findsOneWidget);
    expect(find.text('7:38'), findsOneWidget);
    for (final button in tester.widgetList<IconButton>(
      find.widgetWithIcon(IconButton, Icons.add),
    )) {
      expect(button.onPressed, isNull);
    }
  });

  for (final matchingIds in [true, false]) {
    testWidgets(
      'restaura pausas solo con partes en el mismo orden: $matchingIds',
      (tester) async {
        final prefs = MemoryPrefs({
          _pausesKey: jsonEncode({
            'partIds': matchingIds
                ? ['first', 'second', 'last']
                : ['second', 'first', 'last'],
            'pausesMs': [800000, -5000],
          }),
        });
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: ConfiguratorTestRepository({'practice': practice}),
            player: ConfiguratorTestPlayer(),
            prefs: prefs,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(
          tester.widget<Slider>(find.byType(Slider)).value,
          matchingIds ? 725 : 145,
        );
      },
    );
  }

  testWidgets('guarda el fondo y abre el reproductor con el audio preparado', (
    tester,
  ) async {
    final pending = Completer<RenderedTrack>();
    final repository = ConfiguratorTestRepository({'practice': practice})
      ..render = () => pending.future;
    final prefs = MemoryPrefs({});
    final player = ConfiguratorTestPlayer();
    final observer = ConfiguratorTestObserver();
    await tester.pumpWidget(
      configuratorTestApp(
        home: _screen,
        repository: repository,
        player: player,
        prefs: prefs,
        observers: [observer],
      ),
    );
    await tester.pump();

    expect(_backgroundPicker(tester).value, kNoneBackgroundSoundId);
    _backgroundPicker(tester).onChanged!('rain');
    await tester.pump();
    expect(prefs.get(_soundKey), isNull);
    final start = find.text('Comenzar');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    expect(find.bySemanticsLabel('Comenzar'), findsOneWidget);
    expect(prefs.get(_soundKey), isNull);
    expect(player.prepared, isEmpty);
    final (id, revision, ids, pauses) = repository.requests.single;
    expect(id, 'practice');
    expect(revision, 'first-revision');
    expect(ids, ['first', 'second', 'last']);
    expect(pauses, [5000, 15000]);

    pending.complete(renderedPractice);
    await tester.idle();
    final request = player.prepared.single;
    expect(request.remoteUrl, renderedPractice.url);
    expect(request.duration, renderedPractice.durationMs);
    expect(request.fileId, renderedPractice.fileId);
    expect(request.trackId, practice.id);
    expect(request.guideName, 'Guía');
    expect(request.artist, practice.artist);
    expect(request.title, practice.title);
    expect(request.description, practice.description);
    expect(request.coverUrl, practice.coverUrl);
    // El fondo sigue durante las pausas. El reproductor ya maneja las salidas tempranas.
    // Comenzar abre la práctica sin cobrar.
    expect(request.hasBackgroundSound, isTrue);
    expect(jsonDecode(prefs.getString(_soundKey)!)['id'], 'rain');
    final route = observer.pushed.last as MaterialPageRoute<void>;
    expect(
      route.builder(tester.element(find.byType(TrackView))),
      isA<PlayerView>(),
    );
    expect(observer.pushed, hasLength(2));
    expect(player.played, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  for (final pop in [true, false]) {
    testWidgets('ignora un render pendiente al salir o cerrar sesión: $pop', (
      tester,
    ) async {
      final pending = Completer<RenderedTrack>();
      final authEvents = StreamController<AuthStateEvent>.broadcast();
      addTearDown(authEvents.close);
      final repository = ConfiguratorTestRepository({'practice': practice})
        ..render = () => pending.future;
      final savedSound = jsonEncode(rain);
      final prefs = MemoryPrefs({_soundKey: savedSound});
      final player = ConfiguratorTestPlayer();
      final observer = ConfiguratorTestObserver();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        configuratorTestApp(
          home: const Scaffold(),
          repository: repository,
          player: player,
          prefs: prefs,
          navigatorKey: navigator,
          observers: [observer],
          overrides: [
            authStateStreamProvider.overrideWith((ref) => authEvents.stream),
          ],
        ),
      );
      unawaited(
        navigator.currentState!.push(
          MaterialPageRoute(builder: (_) => _screen),
        ),
      );
      await tester.pumpAndSettle();
      expect(_backgroundPicker(tester).value, rain.id);
      _backgroundPicker(tester).onChanged!(kNoneBackgroundSoundId);
      await tester.pump();
      final start = find.text('Comenzar');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pump();
      expect(repository.requests, hasLength(1));

      if (pop) {
        navigator.currentState!.pop();
      } else {
        authEvents.add(AuthStateEvent.forceLogout);
      }
      pending.complete(renderedPractice);
      await tester.pumpAndSettle();
      expect(observer.pushed, hasLength(2));
      expect(player.prepared, isEmpty);
      expect(player.played, isEmpty);
      expect(prefs.getString(_soundKey), savedSound);
      expect(prefs.get(_pausesKey), isNull);
      expect(find.byType(TrackView), pop ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('muestra el aviso de cambio y vuelve a pedir la pista', (
    tester,
  ) async {
    final repository = ConfiguratorTestRepository({'practice': practice})
      ..render = () async => throw const ConflictError();
    final player = ConfiguratorTestPlayer();
    final prefs = MemoryPrefs({});
    await tester.pumpWidget(
      configuratorTestApp(
        home: _screen,
        repository: repository,
        player: player,
        prefs: prefs,
      ),
    );
    await tester.pump();
    repository.tracks['practice'] = practice.copyWith(
      partsRevision: 'new-revision',
    );
    _backgroundPicker(tester).onChanged!('rain');
    await tester.pump();
    final start = find.text('Comenzar');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('La meditación cambió. Vuelve a abrirla.'),
      findsOneWidget,
    );
    expect(repository.fetched, ['practice', 'practice']);
    expect(player.prepared, isEmpty);
    expect(prefs.get(_soundKey), isNull);
  });

  group('meditaciones armables', () {
    const modularPractice = Track(
      id: 'practice',
      title: 'Práctica armable',
      description: 'Descripción',
      coverUrl: 'https://images.medito.space/cover.jpg',
      isPublished: true,
      hasBackgroundSound: false,
      artist: TrackArtist(name: 'Guía', path: ''),
      partsRevision: 'mod-rev-1',
      modularEntitled: true,
      parts: [
        TrackPart(
          id: 'refugio',
          title: 'Refugio',
          durationMs: 60000,
          defaultPauseAfterMs: 10000,
          sectionGroup: 'preliminares',
          optional: true,
          defaultEnabled: true,
          minPauseAfterMs: 10000,
          allowExtraSilence: false,
          silenceWeight: 0,
          variants: [
            TrackPartVariant(
              id: 'full',
              label: 'Completa',
              kind: 'full',
              durationMs: 60000,
            ),
            TrackPartVariant(
              id: 'short',
              label: 'Corta',
              kind: 'short',
              durationMs: 30000,
            ),
            TrackPartVariant(
              id: 'silence',
              label: 'Silencio',
              kind: 'silence',
              durationMs: 20000,
            ),
          ],
        ),
        TrackPart(
          id: 'shamatha',
          title: 'Atención plena',
          durationMs: 120000,
          defaultPauseAfterMs: 30000,
          sectionGroup: 'practica',
          optional: false,
          defaultEnabled: true,
          minPauseAfterMs: 30000,
          allowExtraSilence: true,
          silenceWeight: 100,
        ),
        TrackPart(
          id: 'dedicatoria',
          title: 'Dedicatoria de mérito',
          durationMs: 40000,
          defaultPauseAfterMs: 0,
          sectionGroup: 'dedicatoria',
          optional: true,
          defaultEnabled: true,
        ),
      ],
    );

    testWidgets(
      'permite comenzar con un toque usando los valores recomendados',
      (tester) async {
        final repository = ConfiguratorTestRepository({
          'practice': modularPractice,
        });
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Personalizar partes'), findsOneWidget);
        // Vista por defecto limpia sin lista expandida de pausas individuales.
        expect(find.text('Pausas entre la voz'), findsNothing);
        // Mínimo recomendado: 60+120+40 = 220s voz + 10+30 = 40s pausas mínimas = 260s (4:20).
        expect(find.text('4:20'), findsOneWidget);
        expect(tester.widget<Slider>(find.byType(Slider)).min, 260);

        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.idle();

        final (id, revision, partIds, pausesMs) = repository.requests.single;
        expect(id, 'practice');
        expect(revision, 'mod-rev-1');
        expect(partIds, ['refugio', 'shamatha', 'dedicatoria']);
        expect(pausesMs, [10000, 30000]);
        expect(repository.selectedPartsRequests.single, [
          {'partId': 'refugio'},
          {'partId': 'shamatha'},
          {'partId': 'dedicatoria'},
        ]);
        expect(player.prepared, hasLength(1));
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'abre Personalizar partes, cambia corta/silencio/saltar y guarda preset',
      (tester) async {
        final repository = ConfiguratorTestRepository({
          'practice': modularPractice,
        });
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
          ),
        );
        await tester.pump();
        await tester.pump();

        final customizeButton = find.text('Personalizar partes');
        await tester.ensureVisible(customizeButton);
        await tester.tap(customizeButton);
        await tester.pumpAndSettle();

        expect(find.text('Preliminares'), findsOneWidget);
        expect(find.text('Práctica principal'), findsOneWidget);
        expect(find.text('Dedicatoria'), findsOneWidget);

        // Cambia Refugio a Corta y luego a Silencio.
        await tester.tap(find.text('Corta'));
        await tester.pump();
        expect(find.text('3:50'), findsOneWidget);

        await tester.tap(find.text('Silencio'));
        await tester.pump();
        expect(find.text('3:40'), findsOneWidget);

        // Salta Dedicatoria (el segundo botón Saltar corresponde a Dedicatoria).
        final skipChips = find.text('Saltar');
        await tester.ensureVisible(skipChips.last);
        await tester.tap(skipChips.last);
        await tester.pump();

        // Guarda la configuración con nombre.
        final saveButton = find.text('Guardar configuración');
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pump();
        await tester.enterText(
          find.byType(TextField),
          'Mi práctica matutina',
        );
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Guardar configuración'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Configuración guardada'), findsOneWidget);
        expect(
          repository.savedPresets.any((p) => p.name == 'Mi práctica matutina'),
          isTrue,
        );

        // Aplica y vuelve al configurador.
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.idle();

        final (_, _, partIds, pausesMs) = repository.requests.single;
        expect(partIds, ['refugio', 'shamatha']);
        expect(pausesMs, [10000, 30000]);
        expect(repository.selectedPartsRequests.single, [
          {'partId': 'refugio', 'variantId': 'silence'},
          {'partId': 'shamatha'},
        ]);
        final savedNamed = repository.savedPresets.firstWhere(
          (p) => p.name == 'Mi práctica matutina',
        );
        expect(savedNamed.pausesMs, [10000, 30000]);
        expect(
          (savedNamed.toServerConfigJson()['selectedParts']! as List)[1],
          containsPair('pauseAfterSeconds', 30),
        );
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('restaura automáticamente la última elección guardada', (
      tester,
    ) async {
      final repository = ConfiguratorTestRepository(
        {'practice': modularPractice},
        initialPresets: {
          'practice': const [
            TrackPreset(
              id: 'last-1',
              name: 'Última elección',
              isLastUsed: true,
              selectedParts: [
                SelectedPartChoice(partId: 'refugio', variantId: 'short'),
                SelectedPartChoice(partId: 'shamatha'),
                SelectedPartChoice(partId: 'dedicatoria', enabled: false),
              ],
              pausesMs: [10000, 30000],
            ),
          ],
        },
      );
      await tester.pumpWidget(
        configuratorTestApp(
          home: _screen,
          repository: repository,
          player: ConfiguratorTestPlayer(),
        ),
      );
      await tester.pump();
      await tester.pump();

      // 30s (refugio corta) + 120s (shamatha) + 10s pausa + 30s pausa final de shamatha = 190s = 3:10.
      expect(find.text('3:10'), findsOneWidget);

      final start = find.text('Comenzar');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.idle();

      final (_, _, partIds, pausesMs) = repository.requests.single;
      expect(partIds, ['refugio', 'shamatha']);
      expect(pausesMs, [10000, 30000]);
      expect(repository.selectedPartsRequests.single, [
        {'partId': 'refugio', 'variantId': 'short'},
        {'partId': 'shamatha'},
      ]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'honra modularEntitled=false: permite inicio con un toque y avisa al personalizar',
      (tester) async {
        final unentitled = modularPractice.copyWith(modularEntitled: false);
        final repository = ConfiguratorTestRepository({'practice': unentitled});
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
          ),
        );
        await tester.pump();
        await tester.pump();

        // Muestra aviso sereno y bloquea el control deslizante de duración.
        expect(
          find.textContaining('Personalizar partes y pausas requiere membresía'),
          findsOneWidget,
        );
        expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);

        // Tocar Personalizar partes NO abre la hoja modal; muestra aviso sereno.
        final customize = find.text('Personalizar partes');
        await tester.ensureVisible(customize);
        await tester.tap(customize);
        await tester.pump();
        expect(find.text('Preliminares'), findsNothing);

        // Iniciar con un toque sigue funcionando sin problemas con los defaults.
        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.idle();

        expect(repository.requests, hasLength(1));
        expect(player.prepared, hasLength(1));
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'maneja ApiRejectedError(modular_entitlement_required) sin fallar',
      (tester) async {
        final repository = ConfiguratorTestRepository({
          'practice': modularPractice,
        })
          ..render = () async => throw const ApiRejectedError(
            statusCode: 403,
            code: 'modular_entitlement_required',
            message: 'Requiere membresía activa.',
          );
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
          ),
        );
        await tester.pump();
        await tester.pump();

        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.textContaining('Personalizar partes y pausas requiere membresía'),
          findsWidgets,
        );
        expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
        expect(player.prepared, isEmpty);
      },
    );

    testWidgets(
      'preserva pausa final positiva en duración, render y preset (compatible con no-miembros) (AUDIO-01)',
      (tester) async {
        final trailingModular = modularPractice.copyWith(
          modularEntitled: false,
          parts: [
            modularPractice.parts![0],
            modularPractice.parts![1],
            const TrackPart(
              id: 'dedicatoria',
              title: 'Dedicatoria de mérito',
              durationMs: 40000,
              defaultPauseAfterMs: 15000,
              sectionGroup: 'dedicatoria',
              optional: true,
              defaultEnabled: true,
              minPauseAfterMs: 15000,
              allowExtraSilence: false,
              silenceWeight: 0,
            ),
          ],
        );
        final repository = ConfiguratorTestRepository({
          'practice': trailingModular,
        });
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
          ),
        );
        await tester.pump();
        await tester.pump();

        // 60+120+40 = 220s voz + 10+30+15 = 55s pausas = 275s (4:35).
        expect(find.text('4:35'), findsOneWidget);
        expect(tester.widget<Slider>(find.byType(Slider)).min, 275);
        expect(tester.widget<Slider>(find.byType(Slider)).value, 275);

        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.idle();

        final (_, _, partIds, pausesMs) = repository.requests.single;
        expect(partIds, ['refugio', 'shamatha', 'dedicatoria']);
        expect(pausesMs, [10000, 30000, 15000]);
        expect(player.prepared, hasLength(1));
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'reinicia preset, partes y pausas locales al cambiar de cuenta (AUTH-02)',
      (tester) async {
        var activeUserId = 'user-a';
        final repository = ConfiguratorTestRepository(
          {'practice': modularPractice},
          initialPresets: {
            'practice': const [
              TrackPreset(
                id: 'preset-user-a',
                name: 'Última elección',
                isLastUsed: true,
                selectedParts: [
                  SelectedPartChoice(partId: 'refugio', variantId: 'short'),
                  SelectedPartChoice(partId: 'shamatha'),
                  SelectedPartChoice(partId: 'dedicatoria', enabled: false),
                ],
                pausesMs: [10000, 30000],
              ),
            ],
          },
        );
        final player = ConfiguratorTestPlayer();
        await tester.pumpWidget(
          configuratorTestApp(
            home: _screen,
            repository: repository,
            player: player,
            meOverride: meProvider.overrideWith(
              (_) async => MeModel(id: activeUserId),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        // Account A loaded its custom last-used preset (3:10, without dedicatoria).
        expect(find.text('3:10'), findsOneWidget);

        // Switch active account to Account B (which has no saved presets).
        activeUserId = 'user-b';
        repository.presetsByTrack['practice'] = const <TrackPreset>[];
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TrackView)),
        );
        container.invalidate(meProvider);
        await tester.pump();
        await tester.pump();

        // Local state reset to recommended defaults (4:20 with all 3 parts).
        expect(find.text('4:20'), findsOneWidget);

        final start = find.text('Comenzar');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.idle();

        final (_, _, partIds, pausesMs) = repository.requests.single;
        expect(partIds, ['refugio', 'shamatha', 'dedicatoria']);
        expect(pausesMs, [10000, 30000]);
        await tester.pumpWidget(const SizedBox());
      },
    );
  });
}

DropdownButton<String> _backgroundPicker(WidgetTester tester) =>
    tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
