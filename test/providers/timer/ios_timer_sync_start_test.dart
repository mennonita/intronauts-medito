import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:medito/models/models.dart' show PlaybackRequest;
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/player/ios_audio_handler.dart';
import 'package:medito/services/audio/ios_session_bells.dart';
import 'package:medito/services/timer/ios_timer_run_store.dart';
import 'package:medito/src/audio_pigeon.g.dart';
import 'package:mocktail/mocktail.dart';

class _AudioPlayer extends Mock implements AudioPlayer {}

class _Bells extends Mock implements IosSessionBells {}

class _Source extends Fake implements AudioSource {}

class _Runs extends Mock implements IosTimerRunStore {}

class _Handler extends IosAudioHandler {
  _Handler(AudioPlayer player, this._bells, {super.runStore})
    : super(player: player);

  final IosSessionBells _bells;

  @override
  IosSessionBells get sessionBells => _bells;

  @override
  Future<void> ensureInitialized() async {}
}

const _prep = 30000;
const _planned = 20 * 60000;

/// Hora del servidor cuando el reloj que solo avanza marca cero.
const _serverAtZero = 1700000000000;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_Source());
    registerFallbackValue(Duration.zero);
  });

  late _AudioPlayer player;
  late _Bells bells;
  late _Handler handler;
  late int monotonic;
  late ServerClock clock;
  late bool playing;
  late List<String> expired;
  late List<int> seeks;

  setUp(() {
    player = _AudioPlayer();
    bells = _Bells();
    monotonic = 0;
    playing = false;
    expired = [];
    seeks = [];
    clock = ServerClock(monotonicMs: () => monotonic)
      ..addSample(sentMs: 0, receivedMs: 0, serverNowMs: _serverAtZero);
    when(player.pause).thenAnswer((_) async => playing = false);
    when(() => player.setSpeed(1)).thenAnswer((_) async {});
    when(() => player.setAudioSource(any())).thenAnswer((_) async => null);
    when(() => player.setLoopMode(LoopMode.off)).thenAnswer((_) async {});
    when(player.stop).thenAnswer((_) async => playing = false);
    when(player.play).thenAnswer((_) async => playing = true);
    when(() => player.playing).thenAnswer((_) => playing);
    when(() => player.seek(any())).thenAnswer((invocation) async {
      seeks.add(
        (invocation.positionalArguments.first as Duration).inMilliseconds,
      );
    });
    when(bells.disable).thenAnswer((_) async {});
    when(
      () => bells.setBellCues(
        cues: any(named: 'cues'),
        enabled: any(named: 'enabled'),
        volume: any(named: 'volume'),
        output: any(named: 'output'),
      ),
    ).thenAnswer((_) async {});
    handler = _Handler(player, bells)
      ..syncClock = clock
      ..onSyncExpired = expired.add;
  });

  /// Solicitud sincronizada cuya campana de inicio cae [anchorIn] ms después
  /// de la hora actual del servidor.
  PlaybackRequest request(int anchorIn, {String runId = 'run-1'}) =>
      timerPlaybackRequest(
        mode: TimerMode.countdown,
        duration: const Duration(milliseconds: _planned),
        filePath: '/tmp/timer.wav',
        title: 'Temporizador',
        prepMs: _prep,
        runId: runId,
      ).copyWith(timerSyncAnchorServerMs: clock.nowMs()! + anchorIn);

  Track track(PlaybackRequest request) => Track(
    id: request.trackId,
    title: request.title,
    fileId: request.fileId,
    description: '',
    imageUrl: '',
  );

  Future<void> load(PlaybackRequest request) =>
      handler.setUrl(null, request, track(request));

  test('un solo salto antes de play; al reanudar no hay otro', () async {
    await load(request(10000));
    verify(() => bells.timerSynced = true).called(1);
    monotonic = 2000;
    await handler.play();
    expect(seeks, [_prep - 8000]);
    verifyInOrder([() => player.seek(any()), player.play]);

    await handler.pause();
    monotonic = 60000;
    await handler.play();
    expect(seeks, [_prep - 8000]);
    verify(player.play).called(1);
  });

  test(
    'con 0, 2 y 8 s de retraso la campana de inicio cae en el ancla',
    () async {
      for (final delay in [0, 2000, 8000]) {
        seeks.clear();
        playing = false;
        final start = monotonic;
        await load(request(10000, runId: 'run-$delay'));
        monotonic = start + delay;
        await handler.play();
        // Desde la posición del salto faltan justo los ms que quedan al ancla.
        expect(_prep - seeks.single, 10000 - delay, reason: 'retraso $delay');
        await handler.stopPlayback();
      }
    },
  );

  test('quien entra tarde arranca con el audio ya avanzado', () async {
    await load(request(-7 * 60000));
    await handler.play();
    expect(seeks, [_prep + 7 * 60000]);
    verify(player.play).called(1);
  });

  test('cambiar la hora (±1 h) entre la solicitud y el inicio no mueve la '
      'posición', () async {
    for (final shift in [-3600000, 3600000]) {
      seeks.clear();
      playing = false;
      final start = monotonic;
      await load(request(10000, runId: 'run-$shift'));
      // Llega una muestra nueva y mejor con la hora corrida una hora, y
      // además se descartan las anteriores: el ancla ya quedó fija.
      clock
        ..discardSamples()
        ..addSample(
          sentMs: monotonic,
          receivedMs: monotonic,
          serverNowMs: _serverAtZero + monotonic + shift,
        );
      monotonic = start + 3000;
      await handler.play();
      expect(seeks, [_prep - 7000], reason: 'corrimiento $shift');
      await handler.stopPlayback();
      clock
        ..discardSamples()
        ..addSample(
          sentMs: monotonic,
          receivedMs: monotonic,
          serverNowMs: _serverAtZero + monotonic,
        );
    }
  });

  test('una pausa durante el salto deja el reproductor en pausa', () async {
    final seeking = Completer<void>();
    when(() => player.seek(any())).thenAnswer((_) => seeking.future);
    await load(request(10000));
    final starting = handler.play();
    await untilCalled(() => player.seek(any()));
    await handler.pause();
    seeking.complete();
    await starting;
    verifyNever(player.play);
    expect(playing, isFalse);
  });

  test('otra sesión cargada durante el salto no arranca la anterior', () async {
    final seeking = Completer<void>();
    when(() => player.seek(any())).thenAnswer((_) => seeking.future);
    await load(request(10000));
    final starting = handler.play();
    await untilCalled(() => player.seek(any()));
    final other = timerPlaybackRequest(
      mode: TimerMode.countdown,
      duration: const Duration(minutes: 5),
      filePath: '/tmp/otro.wav',
      title: 'Otro',
      runId: 'run-2',
    );
    await load(other);
    seeking.complete();
    await starting;
    verifyNever(player.play);
    expect(handler.timerRunId, 'run-2');
  });

  test('con 59 s por delante nunca suena y avisa una sola vez', () async {
    await load(request(-(_planned - 59000)));
    await handler.play();
    await handler.play();
    verifyNever(player.play);
    expect(seeks, isEmpty);
    expect(expired, ['run-1']);
  });

  test('con 61 s por delante suena, y nada lo cancela después aunque el '
      'primer aviso de posición llegue pasado el minuto', () async {
    await load(request(-(_planned - 61000)));
    await handler.play();
    verify(player.play).called(1);
    expect(seeks, [_prep + _planned - 61000]);
    // El primer aviso de posición llega 5 s después: quedan 56 s.
    monotonic += 5000;
    when(
      () => player.position,
    ).thenReturn(const Duration(milliseconds: _prep + _planned - 56000));
    handler.correctSyncDrift();
    expect(expired, isEmpty);
    expect(seeks.length, 1);
    expect(playing, isTrue);
    verifyNever(player.stop);
  });

  test('con 61 s por delante y un salto que tarda 2 s ya no suena: el '
      'vencimiento se revisa justo antes de reproducir (CM-2C-03)', () async {
    when(() => player.seek(any())).thenAnswer((invocation) async {
      seeks.add(
        (invocation.positionalArguments.first as Duration).inMilliseconds,
      );
      monotonic += 2000;
    });
    await load(request(-(_planned - 61000)));
    await handler.play();
    verifyNever(player.play);
    expect(expired, ['run-1']);
    await handler.play();
    verifyNever(player.play);
    expect(expired, ['run-1']);
  });

  test('un salto que tarda se vuelve a acomodar antes de reproducir', () async {
    var slow = true;
    when(() => player.seek(any())).thenAnswer((invocation) async {
      seeks.add(
        (invocation.positionalArguments.first as Duration).inMilliseconds,
      );
      if (slow) monotonic += 2000;
      slow = false;
    });
    await load(request(10000));
    await handler.play();
    expect(seeks, [_prep - 10000, _prep - 8000]);
    verifyInOrder([
      () => player.seek(any()),
      () => player.seek(any()),
      player.play,
    ]);
  });

  test('otra orden de reproducir durante el salto espera y no se salta el '
      'acomodo (CM-2C-03)', () async {
    final seeking = Completer<void>();
    when(() => player.seek(any())).thenAnswer((invocation) {
      seeks.add(
        (invocation.positionalArguments.first as Duration).inMilliseconds,
      );
      return seeking.future;
    });
    await load(request(10000));
    final first = handler.play();
    await untilCalled(() => player.seek(any()));
    final second = handler.play();
    await Future<void>.delayed(Duration.zero);
    verifyNever(player.play);
    seeking.complete();
    await Future.wait([first, second]);
    // La orden más nueva gana: espera el salto en curso, se acomoda con la
    // hora de ese momento y suena una sola vez.
    verify(player.play).called(1);
    expect(seeks, [_prep - 10000, _prep - 10000]);
  });

  test('pausa durante el salto y luego reproducir: se acomoda de nuevo con '
      'la hora de ese momento', () async {
    final seeking = Completer<void>();
    var calls = 0;
    when(() => player.seek(any())).thenAnswer((invocation) {
      seeks.add(
        (invocation.positionalArguments.first as Duration).inMilliseconds,
      );
      return calls++ == 0 ? seeking.future : Future<void>.value();
    });
    await load(request(10000));
    final first = handler.play();
    await untilCalled(() => player.seek(any()));
    await handler.pause();
    seeking.complete();
    await first;
    monotonic += 4000;
    await handler.play();
    expect(seeks, [_prep - 10000, _prep - 6000]);
    verify(player.play).called(1);
  });

  test('en la preparación corrige el desfase hasta tres veces', () async {
    await load(request(20000));
    await handler.play();
    expect(seeks, [10000]);
    Future<void> tick(int nowMs, int positionMs) async {
      monotonic = nowMs;
      when(
        () => player.position,
      ).thenReturn(Duration(milliseconds: positionMs));
      handler.correctSyncDrift();
      await Future<void>.delayed(Duration.zero);
    }

    await tick(1000, 10900); // 100 ms: se deja
    expect(seeks, [10000]);
    await tick(1000, 10500);
    await tick(2000, 11600);
    await tick(3000, 12600);
    expect(seeks, [10000, 11000, 12000, 13000]);
    await tick(4000, 13000); // ya van tres
    expect(seeks.length, 4);
  });

  test('después de una pausa o cerca del inicio ya no se corrige', () async {
    await load(request(20000));
    await handler.play();
    await handler.pause();
    playing = true;
    monotonic = 5000;
    when(() => player.position).thenReturn(const Duration(seconds: 11));
    handler.correctSyncDrift();
    expect(seeks, [10000]);

    await handler.stopPlayback();
    seeks.clear();
    playing = false;
    await load(request(20000, runId: 'run-2'));
    await handler.play();
    when(
      () => player.position,
    ).thenReturn(const Duration(milliseconds: _prep - 1500));
    handler.correctSyncDrift();
    when(() => player.position).thenReturn(const Duration(seconds: 12));
    handler.correctSyncDrift();
    expect(seeks.length, 1);
  });

  test('la posición del salto de inicio no se guarda como práctica; la del '
      'audio ya arrancado sí (CM-2C-16)', () async {
    final runs = _Runs();
    when(
      () => runs.updatePosition(
        any(),
        any(),
        force: any(named: 'force'),
        endPassed: any(named: 'endPassed'),
      ),
    ).thenAnswer((_) async => true);
    when(() => player.position).thenReturn(const Duration(seconds: 20));
    handler = _Handler(player, bells, runStore: runs)
      ..syncClock = clock
      ..onSyncExpired = expired.add;
    await load(request(10000));
    handler.trackTimerPositionForTesting(force: true);
    verifyNever(
      () => runs.updatePosition(
        any(),
        any(),
        force: any(named: 'force'),
        endPassed: any(named: 'endPassed'),
      ),
    );
    await handler.play();
    handler.trackTimerPositionForTesting(force: true);
    verify(
      () => runs.updatePosition(
        'run-1',
        20000,
        force: true,
        endPassed: any(named: 'endPassed'),
      ),
    ).called(1);
  });

  test('sin hora del servidor la sesión sincronizada no se carga', () async {
    final synced = request(10000);
    clock.discardSamples();
    await expectLater(load(synced), throwsStateError);
  });

  test('una sesión normal no salta ni marca las campanas', () async {
    final plain = timerPlaybackRequest(
      mode: TimerMode.countdown,
      duration: const Duration(minutes: 5),
      filePath: '/tmp/timer.wav',
      title: 'Temporizador',
      prepMs: 10000,
    );
    await load(plain);
    await handler.play();
    expect(seeks, isEmpty);
    verify(() => bells.timerSynced = false).called(1);
    verify(player.play).called(1);
  });
}
