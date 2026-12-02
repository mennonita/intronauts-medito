import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/timer/bell_sound.dart';
import 'package:medito/models/timer/timer_bell_settings.dart';
import 'package:medito/services/audio/ios_session_bells.dart';
import 'package:medito/services/timer/timer_end_backup.dart';
import 'package:timezone/timezone.dart' as tz;

class _Player extends Mock implements AudioPlayer {}

class _Backup implements TimerEndBackupScheduler {
  int cancels = 0;

  @override
  Future<void> schedule({
    required int id,
    required tz.TZDateTime at,
    required String title,
    required String body,
    required bool sound,
  }) async {}

  @override
  Future<void> cancel(int id) async => cancels++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Player primary;
  late _Player bell;
  late StreamController<Duration> positions;
  late StreamController<Duration> bellPositions;
  late StreamController<ProcessingState> bellStates;
  late _Backup backup;
  var endCues = 0;
  late StreamController<PositionDiscontinuity> discontinuities;
  late List<_Player> createQueue;
  late IosSessionBells controller;
  var position = Duration.zero;
  var playing = false;
  var processing = ProcessingState.ready;
  var mono = 0;
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() {
    primary = _Player();
    bell = _Player();
    positions = StreamController<Duration>.broadcast(sync: true);
    bellPositions = StreamController<Duration>.broadcast(sync: true);
    bellStates = StreamController<ProcessingState>.broadcast(sync: true);
    backup = _Backup();
    endCues = 0;
    discontinuities = StreamController<PositionDiscontinuity>.broadcast(
      sync: true,
    );
    createQueue = [bell];
    when(() => bell.positionStream).thenAnswer((_) => bellPositions.stream);
    when(() => bell.processingStateStream).thenAnswer((_) => bellStates.stream);
    position = Duration.zero;
    playing = false;
    processing = ProcessingState.ready;
    when(() => primary.positionStream).thenAnswer((_) => positions.stream);
    when(
      () => primary.playerStateStream,
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => primary.positionDiscontinuityStream,
    ).thenAnswer((_) => discontinuities.stream);
    when(() => primary.position).thenAnswer((_) => position);
    mono = 0;
    // Por omisión cada lectura es un aviso nativo nuevo con la posición actual.
    when(
      () => primary.playbackEvent,
    ).thenAnswer((_) => PlaybackEvent(updatePosition: position));
    when(() => primary.speed).thenReturn(1.0);
    when(() => primary.playing).thenAnswer((_) => playing);
    when(() => primary.processingState).thenAnswer((_) => processing);
    when(() => primary.duration).thenReturn(const Duration(minutes: 10));
    when(
      () => bell.setAsset(kSessionBellAsset),
    ).thenAnswer((_) async => const Duration(seconds: 6));
    when(() => bell.setVolume(any())).thenAnswer((_) async {});
    when(() => bell.seek(Duration.zero)).thenAnswer((_) async {});
    when(() => bell.play()).thenAnswer((_) async {});
    when(() => bell.pause()).thenAnswer((_) async {});
    when(() => bell.stop()).thenAnswer((_) async {});
    when(bell.dispose).thenAnswer((_) async {});
    when(() => bell.processingState).thenReturn(ProcessingState.ready);
    when(() => bell.playing).thenReturn(false);
    when(() => bell.position).thenReturn(Duration.zero);
    controller =
        IosSessionBells(
            primary,
            createPlayer: () => createQueue.removeAt(0),
            monotonicMs: () => mono,
          )
          ..endBackup = TimerEndBackup(scheduler: backup)
          ..onEndCueStarted = () => endCues++;
  });

  tearDown(() async {
    await controller.disable();
    await positions.close();
    await bellPositions.close();
    await bellStates.close();
    await discontinuities.close();
  });

  test(
    'paused selection waits for playback and resume does not duplicate cue',
    () async {
      await controller.enable(.5);
      verifyNever(() => bell.play());
      playing = true;
      positions.add(position);
      await flush();
      verify(() => bell.play()).called(1);
      playing = false;
      positions.add(position);
      playing = true;
      positions.add(position);
      await flush();
      verifyNever(() => bell.play());
      position = const Duration(minutes: 5);
      positions.add(position);
      await flush();
      verify(() => bell.play()).called(1);
    },
  );

  test(
    'completion pauses the bell without starting or awaiting a final ring',
    () async {
      await controller.enable(.5);
      processing = ProcessingState.completed;
      positions.add(const Duration(minutes: 10));
      await flush();
      verifyNever(() => bell.play());
      verify(() => bell.pause()).called(greaterThanOrEqualTo(1));
    },
  );

  test('deselecting while asset loads prevents stale playback', () async {
    playing = true;
    final loading = Completer<Duration?>();
    when(
      () => bell.setAsset(kSessionBellAsset),
    ).thenAnswer((_) => loading.future);
    final enabling = controller.enable(.5);
    await controller.disable();
    loading.complete(const Duration(seconds: 6));
    await enabling;
    verifyNever(() => bell.play());
  });

  test('a full session rings at beginning, middle and end', () async {
    await controller.enable(.5);
    playing = true;
    positions.add(Duration.zero);
    await flush();
    verify(() => bell.play()).called(1);
    position = const Duration(minutes: 5);
    positions.add(position);
    await flush();
    verify(() => bell.play()).called(1);
    position = const Duration(seconds: 594);
    positions.add(position);
    await flush();
    verify(() => bell.play()).called(1);
    position = const Duration(minutes: 10);
    processing = ProcessingState.completed;
    positions.add(position);
    await flush();
    verifyNever(() => bell.play());
  });
  test(
    'precarga el inicio y toca al llegar al tiempo previsto sin completar el archivo',
    () async {
      await controller.setBellCues(
        cues: const [
          TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
          TimerBellCue(60000, TimerBellKind.interval, kSessionBellAsset),
          TimerBellCue(180000, TimerBellKind.end, kSessionBellAsset),
        ],
        enabled: true,
        volume: .5,
      );
      verify(() => bell.setAsset(kSessionBellAsset)).called(1);
      verifyNever(() => bell.play());
      playing = true;
      positions.add(Duration.zero);
      await flush();
      verify(() => bell.play()).called(1);
      bellStates.add(ProcessingState.completed);
      position = const Duration(minutes: 3);
      positions.add(position);
      await flush();
      verify(() => bell.play()).called(1);
      expect(endCues, 1);
      expect(backup.cancels, 1);
      bellPositions.add(const Duration(milliseconds: 100));
      expect(controller.stopBellsAndReportEnd(), isTrue);
      position += const Duration(seconds: 1);
      positions.add(position);
      await flush();
      verifyNever(() => bell.play());
    },
  );

  test('el cierre silenciado se consume y no se reporta como oído', () async {
    await controller.setBellCues(
      cues: const [
        TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
        TimerBellCue(60000, TimerBellKind.end, kSessionBellAsset),
      ],
      enabled: false,
      volume: .5,
    );
    verify(() => bell.setAsset(kSessionBellAsset)).called(1);
    playing = true;
    positions.add(Duration.zero);
    position = const Duration(minutes: 1);
    positions.add(position);
    await controller.setTimerEnabled(true, .5);
    verifyNever(() => bell.setAsset(kSessionBellAsset));
    positions.add(position);
    await flush();
    verifyNever(() => bell.play());
    expect(controller.stopBellsAndReportEnd(), isFalse);
  });

  test(
    'detener durante el salto del cierre cancela el sonido pendiente',
    () async {
      await controller.setBellCues(
        cues: const [TimerBellCue(60000, TimerBellKind.end, kSessionBellAsset)],
        enabled: true,
        volume: .5,
      );
      final seeking = Completer<void>();
      final seekingStarted = Completer<void>();
      when(() => bell.seek(Duration.zero)).thenAnswer((_) {
        seekingStarted.complete();
        return seeking.future;
      });
      playing = true;
      position = const Duration(minutes: 1);
      positions.add(position);
      await seekingStarted.future;
      expect(controller.stopBellsAndReportEnd(), isFalse);
      seeking.complete();
      await flush();
      verifyNever(() => bell.play());
    },
  );

  test('conserva el último interruptor antes y durante la precarga', () async {
    final loading = Completer<Duration?>();
    when(
      () => bell.setAsset(kSessionBellAsset),
    ).thenAnswer((_) => loading.future);

    final installing = controller.setBellCues(
      cues: const [
        TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
        TimerBellCue(8000, TimerBellKind.interval, kSessionBellAsset),
      ],
      enabled: true,
      volume: .5,
    );
    await controller.setTimerEnabled(false, .5);
    await flush();
    await controller.setTimerEnabled(true, .5);
    await controller.setTimerEnabled(false, .5);
    loading.complete(const Duration(seconds: 6));
    await installing;

    expect(controller.enabled, isFalse);
    playing = true;
    positions.add(Duration.zero);
    await flush();
    verifyNever(() => bell.play());
    await controller.setTimerEnabled(true, .5);
    position = const Duration(seconds: 8);
    positions.add(position);
    await flush();
    verify(() => bell.play()).called(1);
  });

  test(
    'una campana que llega mientras suena otra espera a que termine',
    () async {
      final second = _Player();
      createQueue.add(second);
      final selected = BellSound.resolve('kalimba').assetKey;
      final loading = Completer<Duration?>();
      final secondStates = StreamController<ProcessingState>.broadcast(
        sync: true,
      );
      addTearDown(secondStates.close);
      when(() => second.setAsset(selected)).thenAnswer((_) => loading.future);
      when(() => second.setVolume(any())).thenAnswer((_) async {});
      when(() => second.seek(Duration.zero)).thenAnswer((_) async {});
      when(second.play).thenAnswer((_) async {});
      when(second.pause).thenAnswer((_) async {});
      when(second.dispose).thenAnswer((_) async {});
      when(() => second.processingState).thenReturn(ProcessingState.ready);
      when(() => second.playing).thenReturn(true);
      when(
        () => second.processingStateStream,
      ).thenAnswer((_) => secondStates.stream);

      final preload = controller.setBellCues(
        cues: [
          const TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
          TimerBellCue(8000, TimerBellKind.interval, selected),
          TimerBellCue(16000, TimerBellKind.interval, selected),
        ],
        enabled: true,
        volume: .5,
      );
      await flush();
      verify(() => second.setAsset(selected)).called(1);
      controller.setVolume(.8);
      verify(() => bell.setVolume(.8)).called(1);
      verify(() => second.setVolume(.8)).called(1);
      loading.complete(const Duration(seconds: 4));
      await preload;
      verify(() => second.setVolume(.8)).called(1);

      playing = true;
      positions.add(position);
      await flush();
      verify(bell.play).called(1);
      when(() => bell.playing).thenReturn(true);

      // La segunda llega mientras la primera suena: no la corta.
      position = const Duration(seconds: 8);
      positions.add(position);
      await flush();
      verifyNever(bell.pause);
      verifyNever(second.play);

      bellStates.add(ProcessingState.completed);
      await flush();
      verifyInOrder([() => second.seek(Duration.zero), second.play]);
      verifyNever(bell.pause);
    },
  );

  test('al final del archivo suena completa la campana en fila', () async {
    await controller.setBellCues(
      cues: const [
        TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
        TimerBellCue(60000, TimerBellKind.end, kSessionBellAsset),
      ],
      enabled: true,
      volume: .5,
    );
    playing = true;
    positions.add(Duration.zero);
    await flush();
    verify(bell.play).called(1);
    when(() => bell.playing).thenReturn(true);

    // El archivo termina con la campana de inicio sonando y el final atrasado.
    position = const Duration(seconds: 61);
    processing = ProcessingState.completed;
    playing = false;
    positions.add(position);
    await flush();
    verifyNever(bell.pause);
    var drained = false;
    final draining = controller.waitTimerBells().then((_) => drained = true);
    await flush();
    expect(drained, isFalse);

    bellStates.add(ProcessingState.completed);
    await flush();
    verify(bell.play).called(1);
    expect(endCues, 1);
    expect(drained, isFalse);
    bellStates.add(ProcessingState.completed);
    await draining;
    expect(drained, isTrue);
  });

  test('solo vibración no toca audio y la voz se ignora', () async {
    await controller.setBellCues(
      cues: const [
        TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
        TimerBellCue(60000, TimerBellKind.end, kSessionBellAsset),
      ],
      enabled: true,
      volume: .5,
      output: 'vibration',
    );
    final haptics = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') haptics.add('vibrate');
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    playing = true;
    positions.add(Duration.zero);
    await flush();
    position = const Duration(minutes: 1);
    positions.add(position);
    await flush();
    verifyNever(bell.play);
    expect(haptics, hasLength(2));
    expect(endCues, 1);
    expect(controller.stopBellsAndReportEnd(), isTrue);
  });

  test(
    'una búsqueda cancela el salto pendiente y descarta la campana activa',
    () async {
      await controller.setBellCues(
        cues: const [
          TimerBellCue(0, TimerBellKind.start, kSessionBellAsset),
          TimerBellCue(8000, TimerBellKind.interval, kSessionBellAsset),
        ],
        enabled: true,
        volume: .5,
      );
      final seeking = Completer<void>();
      when(() => bell.seek(Duration.zero)).thenAnswer((_) => seeking.future);
      void seek(int seconds) {
        final before = PlaybackEvent(updatePosition: position);
        position = Duration(seconds: seconds);
        discontinuities.add(
          PositionDiscontinuity(
            PositionDiscontinuityReason.seek,
            before,
            PlaybackEvent(updatePosition: position),
          ),
        );
      }

      playing = true;
      positions.add(position);
      await flush();
      verify(() => bell.seek(Duration.zero)).called(1);
      seek(2);
      seeking.complete();
      await flush();
      verifyNever(bell.play);

      position = const Duration(seconds: 8);
      positions.add(position);
      await flush();
      verify(bell.play).called(1);
      seek(10);
      await flush();
      // Una al cancelar el salto pendiente y otra al descartar la activa.
      verify(bell.pause).called(2);
      verifyNever(bell.play);
    },
  );

  for (final fallbackWorks in [true, false]) {
    test(
      'espera el respaldo y omite archivos si falla ($fallbackWorks)',
      () async {
        final fallback = bell;
        final selected = BellSound.resolve('kalimba').assetKey;
        final rejected = _Player();
        createQueue.insert(0, rejected);
        when(
          () => rejected.setAsset(selected),
        ).thenThrow(StateError('Archivo dañado'));
        when(rejected.dispose).thenAnswer((_) async {});
        final loading = Completer<Duration?>();
        when(
          () => fallback.setAsset(kSessionBellAsset),
        ).thenAnswer((_) => loading.future);
        var ready = false;
        final preload = controller
            .setBellCues(
              cues: [TimerBellCue(0, TimerBellKind.start, selected)],
              enabled: true,
              volume: .5,
            )
            .then((_) => ready = true);
        await flush();
        verify(() => fallback.setAsset(kSessionBellAsset)).called(1);
        expect(ready, isFalse);
        if (fallbackWorks) {
          loading.complete(const Duration(seconds: 6));
        } else {
          loading.completeError(StateError('Respaldo dañado'));
        }
        await preload;

        playing = true;
        positions.add(position);
        await flush();
        if (fallbackWorks) {
          verify(fallback.play).called(1);
        } else {
          verifyNever(fallback.play);
        }
        verifyNever(rejected.play);
      },
    );
  }

  group('sesión sincronizada («Meditar juntos»)', () {
    const prep = Duration(seconds: 30);

    Future<void> install() async {
      // Como el reproductor real: después de `play()` la campana suena.
      var bellPlaying = false;
      when(() => bell.playing).thenAnswer((_) => bellPlaying);
      when(() => bell.play()).thenAnswer((_) async => bellPlaying = true);
      controller.timerSynced = true;
      await controller.setBellCues(
        cues: const [
          TimerBellCue(30000, TimerBellKind.start, kSessionBellAsset),
          TimerBellCue(630000, TimerBellKind.end, kSessionBellAsset),
        ],
        enabled: true,
        volume: .5,
      );
      playing = true;
    }

    void jumpTo(Duration target) {
      final before = PlaybackEvent(updatePosition: position);
      position = target;
      discontinuities.add(
        PositionDiscontinuity(
          PositionDiscontinuityReason.seek,
          before,
          PlaybackEvent(updatePosition: target),
        ),
      );
    }

    for (final late in [Duration.zero, const Duration(seconds: 3)]) {
      test('el salto de inicio (+${late.inSeconds} s) toca el inicio una '
          'sola vez', () async {
        await install();
        // Primero llega el aviso del salto y después la posición (just_audio
        // la publica cada 200 ms: para entonces la campana ya rebobinó).
        jumpTo(prep + late);
        await flush();
        positions.add(position);
        await flush();
        verify(bell.play).called(1);
        position += const Duration(seconds: 1);
        positions.add(position);
        await flush();
        verifyNever(bell.play);
      });
    }

    test('si el aviso del salto llega después de sonar, no hay segunda '
        'campana ni se corta la que suena', () async {
      await install();
      position = prep;
      positions.add(position);
      await flush();
      verify(bell.play).called(1);
      when(() => bell.playing).thenReturn(true);
      clearInteractions(bell);

      jumpTo(prep);
      await flush();
      position = prep + const Duration(milliseconds: 500);
      positions.add(position);
      await flush();
      verifyNever(bell.play);
      verifyNever(bell.pause);
      verifyNever(bell.stop);
    });

    test('una corrección durante la preparación no toca nada', () async {
      await install();
      jumpTo(const Duration(seconds: 12));
      positions.add(position);
      await flush();
      jumpTo(const Duration(milliseconds: 12400));
      positions.add(position);
      await flush();
      verifyNever(bell.play);
      position = prep;
      positions.add(position);
      await flush();
      verify(bell.play).called(1);
    });

    test('adelantar la hora del teléfono no dispara campanas: cuenta la '
        'posición nativa y un reloj que solo avanza (CM-2C-15)', () async {
      var native = PlaybackEvent(updatePosition: const Duration(seconds: 25));
      when(() => primary.playbackEvent).thenAnswer((_) => native);
      await install();
      positions.add(position);
      native = PlaybackEvent(updatePosition: const Duration(seconds: 25));
      positions.add(position);
      await flush();
      // `just_audio` suma la hora del teléfono: aquí saltaría 20 minutos.
      position = const Duration(minutes: 20);
      positions.add(position);
      await flush();
      verifyNever(bell.play);
      // Pasan 5 s de verdad: suena solo el inicio.
      mono += 5000;
      positions.add(position);
      await flush();
      verify(bell.play).called(1);
    });

    test(
      'sin sincronía, el mismo salto consume la campana de inicio',
      () async {
        await install();
        controller.timerSynced = false;
        jumpTo(prep + const Duration(seconds: 3));
        positions.add(position);
        await flush();
        verifyNever(bell.play);
      },
    );
  });

  group('MonotonicPlayerPosition (CM-2C-15)', () {
    test('no avanza hasta el aviso nativo posterior a `play()`; luego avanza '
        'con el reloj monotónico y no con la hora del teléfono', () {
      final player = _Player();
      var now = 0;
      var event = PlaybackEvent(updatePosition: const Duration(seconds: 10));
      var isPlaying = false;
      when(() => player.playbackEvent).thenAnswer((_) => event);
      when(() => player.playing).thenAnswer((_) => isPlaying);
      when(() => player.processingState).thenReturn(ProcessingState.ready);
      when(() => player.speed).thenReturn(1.0);
      final position = MonotonicPlayerPosition(player, monotonicMs: () => now);
      expect(position.positionMs, 10000);
      // `play()` de just_audio: `playing` y su propio aviso, sin audio nativo.
      isPlaying = true;
      event = PlaybackEvent(updatePosition: const Duration(seconds: 10));
      now += 3000;
      expect(position.positionMs, 10000);
      now += 3000;
      expect(position.positionMs, 10000);
      // El reproductor nativo arranca.
      event = PlaybackEvent(updatePosition: const Duration(seconds: 10));
      expect(position.positionMs, 10000);
      now += 1500;
      expect(position.positionMs, 11500);
      // Pausa: se queda en el último aviso nativo.
      isPlaying = false;
      event = PlaybackEvent(
        updatePosition: const Duration(milliseconds: 11500),
      );
      now += 60000;
      expect(position.positionMs, 11500);
    });
  });
}
