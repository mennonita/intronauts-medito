import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/background_sounds/background_sounds_notifier.dart';
import 'package:medito/providers/player/audio_state_provider.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/services/audio/session_bell_preview.dart';
import 'package:medito/services/timer/timer_device_channel.dart';
import 'package:medito/src/audio_pigeon.g.dart';
import 'package:medito/utils/audio_session_tracker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Preview extends Mock implements SessionBellPreview {}

/// Hora del servidor cuando el reloj que solo avanza marca cero.
const _serverAtZero = 1700000000000;

/// `elapsedRealtime()` de Android cuando el reloj que solo avanza marca cero.
const _nativeAtZero = 987654;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int monotonic;
  late ServerClock clock;
  late PlayerProvider player;
  late ProviderContainer container;
  late List<AudioData> played;
  late List<String> nativeCalls;
  late int? Function() nativeElapsed;
  late void Function() onServiceStart;
  late List<TimerRunCloseResult> closes;

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void host(
    String api,
    String method,
    MessageCodec<Object?> codec,
    FutureOr<Object?> Function(Object? message) handle,
  ) {
    final channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.medito.$api.$method',
      codec,
    );
    messenger.setMockDecodedMessageHandler(channel, (message) async {
      nativeCalls.add(method);
      return [await handle(message)];
    });
    addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
  }

  void audioHost(String method, FutureOr<Object?> Function(Object?) handle) =>
      host(
        'MeditoAudioServiceApi',
        method,
        MeditoAudioServiceApi.pigeonChannelCodec,
        handle,
      );

  /// Solicitud sincronizada cuya campana de inicio cae [anchorIn] ms después
  /// de la hora actual del servidor.
  PlaybackRequest synced(int anchorIn) => timerPlaybackRequest(
    mode: TimerMode.countdown,
    duration: const Duration(minutes: 20),
    filePath: '/tmp/timer.wav',
    title: 'Temporizador',
    seed: 42,
    prepMs: 30000,
  ).copyWith(timerSyncAnchorServerMs: clock.nowMs()! + anchorIn);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final tracker = AudioSessionTracker.instance;
    final defaultLog = AudioSessionTracker.logSink;
    tracker.resetForTesting();
    AudioSessionTracker.logSink = (_, _) async {};
    addTearDown(() {
      tracker.resetForTesting();
      AudioSessionTracker.logSink = defaultLog;
    });
    monotonic = 0;
    clock = ServerClock(monotonicMs: () => monotonic)
      ..addSample(sentMs: 0, receivedMs: 0, serverNowMs: _serverAtZero);
    played = [];
    nativeCalls = [];
    nativeElapsed = () => _nativeAtZero + monotonic;
    onServiceStart = () {};
    final preview = _Preview();
    when(preview.stop).thenAnswer((_) async {});
    container = ProviderContainer(
      overrides: [
        sessionBellPreviewProvider.overrideWithValue(preview),
        playerProvider.overrideWith(
          () => PlayerProvider(useAndroidAudio: true),
        ),
        audioStateProvider.overrideWith(AudioStateNotifier.new),
        backgroundSoundsNotifierProvider.overrideWith(
          BackgroundSoundsNotifier.new,
        ),
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        serverClockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);
    player = container.read(playerProvider.notifier);
    closes = [];
    final subscription = player.timerCloses.listen(closes.add);
    addTearDown(subscription.cancel);

    TimerDeviceChannel.debugIsAndroid = true;
    addTearDown(() => TimerDeviceChannel.debugIsAndroid = null);
    const device = MethodChannel('intronauts/timer_device');
    messenger.setMockMethodCallHandler(device, (call) async {
      if (call.method != 'elapsedRealtimeMs') return null;
      nativeCalls.add('elapsedRealtimeMs');
      return nativeElapsed();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(device, null));

    host(
      'MeditoAndroidAudioServiceManager',
      'startService',
      MeditoAndroidAudioServiceManager.pigeonChannelCodec,
      (_) {
        onServiceStart();
        return null;
      },
    );
    host(
      'MeditoAndroidAudioServiceManager',
      'isServiceReady',
      MeditoAndroidAudioServiceManager.pigeonChannelCodec,
      (_) => true,
    );
    audioHost('setBellCues', (_) => null);
    audioHost('setBackgroundSoundVolume', (_) => null);
    audioHost('setSessionBells', (_) => null);
    audioHost('playAudio', (message) {
      played.add((message! as List<Object?>).single! as AudioData);
      return true;
    });
  });

  Future<void> start(PlaybackRequest request) async {
    player.prepare(request);
    expect(player.reserveStart(request.timerRunId), isTrue);
    await player.play(request);
  }

  test('el ancla viaja como un instante de elapsedRealtime', () async {
    await start(synced(10000));
    expect(played.single.timerSyncAnchorElapsedMs, _nativeAtZero + 10000);
    expect(played.single.timerPrepMs, 30000);
    expect(nativeCalls.where((call) => call == 'elapsedRealtimeMs').length, 3);
  });

  test('que playAudio salga 1 s más tarde no mueve el ancla', () async {
    final request = synced(10000);
    // El servicio tarda un segundo en arrancar antes de `playAudio`.
    onServiceStart = () => monotonic += 1000;
    await start(request);
    expect(monotonic, greaterThanOrEqualTo(1000));
    expect(played.single.timerSyncAnchorElapsedMs, _nativeAtZero + 10000);
  });

  test('se queda con la lectura nativa de viaje más corto', () async {
    var reads = 0;
    nativeElapsed = () {
      // La primera y la tercera lectura tardan 400 ms; la segunda, nada.
      final slow = reads++ != 1;
      final value = _nativeAtZero + monotonic;
      if (slow) monotonic += 400;
      return value;
    };
    await start(synced(10000));
    expect(played.single.timerSyncAnchorElapsedMs, _nativeAtZero + 10000);
  });

  test(
    'una sesión normal no lleva ancla ni consulta el reloj nativo',
    () async {
      final plain = timerPlaybackRequest(
        mode: TimerMode.countdown,
        duration: const Duration(minutes: 3),
        filePath: '/tmp/timer.wav',
        title: 'Temporizador',
        seed: 42,
      );
      await start(plain);
      expect(played.single.timerSyncAnchorElapsedMs, isNull);
      expect(nativeCalls, isNot(contains('elapsedRealtimeMs')));
    },
  );

  test(
    'sin reloj nativo el inicio falla en vez de empezar sin sincronía',
    () async {
      nativeElapsed = () => null;
      final request = synced(10000);
      player.prepare(request);
      expect(player.reserveStart(request.timerRunId), isTrue);
      await expectLater(player.play(request), throwsStateError);
      expect(played, isEmpty);
      expect(player.timerStartFailed.value, request.timerRunId);
    },
  );

  group('la sesión venció antes de sonar', () {
    test(
      'suelta la sesión sin otra parada nativa y sin publicar un cierre',
      () async {
        final request = synced(10000);
        await start(request);
        nativeCalls.clear();
        player.timerSyncStartExpired(42, request.timerRunId);
        await pumpEventQueue();
        expect(player.timerSyncExpired.value, request.timerRunId);
        expect(player.hasActiveSession, isFalse);
        expect(player.isReserved(request.timerRunId), isFalse);
        expect(player.activeTimerRequest, isNull);
        expect(player.timerStartFailed.value, isNull);
        expect(closes, isEmpty);
        // Ni `stopTimerPlayback` ni `stopAudio`: el servicio ya detuvo todo.
        expect(nativeCalls, isEmpty);
        // El plazo de confirmación del inicio ya no dispara un error.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(player.timerStartFailed.value, isNull);
      },
    );

    test('el aviso llega por el puente de pigeon', () async {
      final request = synced(10000);
      await start(request);
      MeditoTimerStopCallbackApi.setUp(player);
      addTearDown(() => MeditoTimerStopCallbackApi.setUp(null));
      await messenger.handlePlatformMessage(
        'dev.flutter.pigeon.medito.MeditoTimerStopCallbackApi'
        '.timerSyncStartExpired',
        MeditoTimerStopCallbackApi.pigeonChannelCodec.encodeMessage([
          42,
          request.timerRunId,
        ]),
        (_) {},
      );
      await pumpEventQueue();
      expect(player.timerSyncExpired.value, request.timerRunId);
    });

    test('el aviso de otra semilla u otra corrida no toca la sesión', () async {
      final request = synced(10000);
      await start(request);
      player
        ..timerSyncStartExpired(7, request.timerRunId)
        ..timerSyncStartExpired(42, 'otra-corrida');
      await pumpEventQueue();
      expect(player.timerSyncExpired.value, isNull);
      expect(player.hasActiveSession, isTrue);
    });
  });
}
