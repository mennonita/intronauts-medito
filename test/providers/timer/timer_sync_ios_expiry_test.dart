import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/player/audio_state_provider.dart';
import 'package:medito/providers/player/ios_audio_handler.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/timer/ios_timer_run_store.dart';
import 'package:medito/src/audio_pigeon.g.dart';
import 'package:medito/utils/audio_session_tracker.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reproductor de iOS de mentira: los avisos que conecta PlayerProvider son
/// campos reales para poder dispararlos desde `play`.
class _AudioHandler extends Mock implements IosAudioHandler {
  @override
  ServerClock? syncClock;

  @override
  void Function(String runId)? onSyncExpired;

  @override
  Future<void> Function()? onTimerStop;
}

class _Track extends Fake implements Track {}

class _FailingPrefs extends Fake implements SharedPreferences {
  _FailingPrefs(this.real);

  final SharedPreferences real;
  bool fail = false;

  @override
  Object? get(String key) => real.get(key);
  @override
  String? getString(String key) => real.getString(key);
  @override
  Future<bool> setString(String key, String value) async =>
      !fail && await real.setString(key, value);
  @override
  Future<bool> remove(String key) async => !fail && await real.remove(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _AudioHandler handler;
  late _FailingPrefs prefs;
  late IosTimerRunStore store;
  late PlayerProvider player;
  late PlaybackRequest request;
  late List<TimerRunCloseResult> closes;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final real = await SharedPreferences.getInstance();
    prefs = _FailingPrefs(real);
    final originalStore = IosTimerRunStore.instance;
    store = IosTimerRunStore(
      prefs: () async => prefs,
      record: (_) async => TimerRecordResult.accepted,
    );
    IosTimerRunStore.instance = store;
    addTearDown(() => IosTimerRunStore.instance = originalStore);
    final originalSink = AudioSessionTracker.logSink;
    AudioSessionTracker.logSink = (_, _) async {};
    AudioSessionTracker.instance.resetForTesting();
    addTearDown(() {
      AudioSessionTracker.logSink = originalSink;
      AudioSessionTracker.instance.resetForTesting();
    });

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(real),
        audioStateProvider.overrideWith(AudioStateNotifier.new),
        playerProvider.overrideWith(
          () => PlayerProvider(useAndroidAudio: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    request = timerPlaybackRequest(
      mode: TimerMode.countdown,
      duration: const Duration(minutes: 20),
      filePath: '/tmp/timer.wav',
      title: 'Temporizador',
      prepMs: 30000,
    ).copyWith(timerSyncAnchorServerMs: 1700000000000);

    registerFallbackValue(_Track());
    handler = _AudioHandler();
    iosAudioHandler = handler;
    when(
      () => handler.setCustomRepeatMode(RepeatMode.none),
    ).thenAnswer((_) async {});
    when(() => handler.setSpeed(1)).thenAnswer((_) async {});
    when(handler.cancelPendingTimerStart).thenAnswer((_) {});
    when(
      () =>
          handler.configureSession(mixWithOthers: any(named: 'mixWithOthers')),
    ).thenAnswer((_) async {});
    when(
      () => handler.setUrl(
        any(),
        request,
        any(),
        timerBells: any(named: 'timerBells'),
      ),
    ).thenAnswer((_) async {});
    when(() => handler.stopRun(any())).thenAnswer((_) async {});
    // En el punto real de inicio el reproductor decide que ya no alcanza.
    when(() => handler.play()).thenAnswer((_) async {
      handler.onSyncExpired!(request.timerRunId);
    });

    player = container.read(playerProvider.notifier);
    closes = [];
    final subscription = player.timerCloses.listen(closes.add);
    addTearDown(subscription.cancel);
    player.prepare(request);
    expect(player.reserveStart(request.timerRunId), isTrue);
  });

  test(
    'descarta la corrida, detiene el audio y avisa sin error ni cierre',
    () async {
      await player.play(request);
      await pumpEventQueue();
      expect(handler.syncClock, isNotNull);
      expect(player.timerSyncExpired.value, request.timerRunId);
      verify(() => handler.stopRun(request.timerRunId)).called(1);
      expect(store.active, isNull);
      expect(player.hasActiveSession, isFalse);
      expect(player.isReserved(request.timerRunId), isFalse);
      expect(player.timerStartFailed.value, isNull);
      expect(closes, isEmpty);
    },
  );

  test('la reserva sigue hasta que el audio paró: otro arranque no entra '
      'durante la parada (CM-2C-05)', () async {
    final stopping = Completer<void>();
    when(() => handler.stopRun(any())).thenAnswer((_) => stopping.future);
    await player.play(request);
    await pumpEventQueue();
    expect(player.hasActiveSession, isTrue);
    expect(player.reserveStart('otra-corrida'), isFalse);
    expect(player.timerSyncExpired.value, isNull);
    stopping.complete();
    await pumpEventQueue();
    expect(player.hasActiveSession, isFalse);
    expect(player.timerSyncExpired.value, request.timerRunId);
    expect(player.reserveStart('otra-corrida'), isTrue);
  });

  test('si el borrado falla, la recuperación la borra sin contarla', () async {
    when(() => handler.stopRun(any())).thenAnswer((_) async {
      prefs.fail = true;
    });
    await player.play(request);
    await pumpEventQueue();
    expect(player.timerSyncExpired.value, request.timerRunId);
    expect(player.hasActiveSession, isFalse);
    // El descarte queda recordado y deja de ser la viva: la recuperación la
    // borra sin contarla como práctica (CM-2C-R3-03).
    expect(store.liveRunId, isNull);
    prefs.fail = false;
    expect(await store.recoverTimerRuns(), isNull);
    expect(store.finished, isEmpty);
    expect(store.active, isNull);
    expect(closes, isEmpty);
  });

  test('el aviso de una corrida que ya no es la activa no hace nada', () async {
    when(() => handler.play()).thenAnswer((_) async {});
    await player.play(request);
    handler.onSyncExpired!('otra-corrida');
    await pumpEventQueue();
    expect(player.timerSyncExpired.value, isNull);
    expect(player.hasActiveSession, isTrue);
    verifyNever(() => handler.stopRun(any()));
  });
}
