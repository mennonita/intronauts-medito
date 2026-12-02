import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/timer/timer_house_content.dart';
import 'package:medito/models/timer/timer_launch.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/providers/timer/timer_content_provider.dart';
import 'package:medito/repositories/background_sounds/background_sounds_repository.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/timer/timer_view.dart';

import '../../helpers/firebase_analytics_test_helper.dart';
import '../../helpers/firebase_test_helper.dart';

const _serverNow = 1700000000000;

class _FakePlayer extends PlayerProvider {
  _FakePlayer() : super(useAndroidAudio: false);

  final prepared = <PlaybackRequest>[];
  final reservedIds = <String>[];

  @override
  PlaybackRequest? build() => null;

  @override
  String get statsOwnerId => 'dueño-1';

  @override
  bool get hasActiveSession => false;

  @override
  bool reserveStart(String runId) {
    reservedIds.add(runId);
    return true;
  }

  @override
  bool isReserved(String runId) => reservedIds.contains(runId);

  @override
  void releaseStart(String runId) => reservedIds.remove(runId);

  @override
  void prepare(PlaybackRequest request) {
    prepared.add(request);
    state = request;
  }

  @override
  Future<void> play(PlaybackRequest request) async {}
}

class _FakeSounds extends Fake implements BackgroundSoundsRepository {
  @override
  BackgroundSoundsModel? getSelectedBgSoundFromSharedPreferences() => null;

  @override
  bool getSessionBellsEnabled({bool forTimer = false}) => true;

  @override
  List<BackgroundSoundsModel> fetchCachedBackgroundSounds() => const [];
}

class _FakeTracks extends Fake implements TrackRepository {
  @override
  Future<Never> fetchTrack(String trackId) =>
      Future.error(Exception('sin red'));
}

class _FakeHouse extends TimerHouseContentNotifier {
  @override
  TimerHouseContent build() => const TimerHouseContent.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await FirebaseTestHelper.initializeFirebaseForTest();
    FirebaseAnalyticsTestHelper.setupFirebaseAnalyticsMocks();
  });

  setUp(() {
    TimerView.prepareTimerFile = (_) async => '/tmp/medito_timer_prueba.wav';
    TimerView.playerPageBuilder = (_) =>
        const Scaffold(body: Text('pantalla-del-reproductor'));
  });

  tearDown(() {
    TimerView.prepareTimerFile = (duration) async => '';
  });

  /// Abre el temporizador sincronizado sobre una pantalla base y devuelve lo
  /// que regresa al cerrarse.
  Future<({List<TimerSyncStart?> results, _FakePlayer player})> open(
    WidgetTester tester, {
    required ServerClock clock,
    required ({int startMs, int endMs}) window,
  }) async {
    final player = _FakePlayer();
    final results = <TimerSyncStart?>[];
    await tester.pumpWidget(
      PreviewShell(
        locale: const Locale('es'),
        prefs: prefsDark,
        overrides: [
          playerProvider.overrideWith(() => player),
          audioStateProvider.overrideWith(AudioStateNotifier.new),
          backgroundSoundsRepositoryProvider.overrideWithValue(_FakeSounds()),
          trackRepositoryProvider.overrideWithValue(_FakeTracks()),
          timerHouseContentProvider.overrideWith(_FakeHouse.new),
          serverClockProvider.overrideWithValue(clock),
        ],
        child: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                results.add(
                  await Navigator.of(context).push<TimerSyncStart>(
                    MaterialPageRoute(
                      builder: (_) => TimerView(
                        source: 'social_session',
                        launch: TimerLaunch(sync: window),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('sala'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('sala'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    return (results: results, player: player);
  }

  ServerClock syncedClock() =>
      ServerClock(monotonicMs: () => 0)
        ..addSample(sentMs: 0, receivedMs: 0, serverNowMs: _serverNow);

  testWidgets('a menos de un minuto del final vuelve a la sala con '
      '«demasiado tarde» y no reserva nada', (tester) async {
    final opened = await open(
      tester,
      clock: syncedClock(),
      window: (startMs: _serverNow - 600000, endMs: _serverNow + 50000),
    );
    expect(opened.results, [TimerSyncStart.tooLate]);
    expect(opened.player.reservedIds, isEmpty);
    expect(find.byType(TimerView), findsNothing);
  });

  testWidgets('sin hora del servidor vuelve a la sala con «falló»', (
    tester,
  ) async {
    final opened = await open(
      tester,
      clock: ServerClock(monotonicMs: () => 0),
      window: (startMs: _serverNow + 10000, endMs: _serverNow + 1210000),
    );
    expect(opened.results, [TimerSyncStart.failed]);
    expect(opened.player.prepared, isEmpty);
  });

  testWidgets('a tiempo: solo cuenta regresiva, preparación de 30 s y el '
      'ancho del grupo', (tester) async {
    final opened = await open(
      tester,
      clock: syncedClock(),
      window: (startMs: _serverNow + 10000, endMs: _serverNow + 1210000),
    );
    expect(opened.results, isEmpty);
    expect(find.text('pantalla-del-reproductor'), findsOneWidget);
    final request = opened.player.prepared.single;
    expect(request.timerSyncAnchorServerMs, _serverNow + 10000);
    expect(request.timerPrepMs, 30000);
    expect(request.timerPlannedDurationMs, 1200000);
    expect(request.timerExtraTime, isFalse);
  });
}
