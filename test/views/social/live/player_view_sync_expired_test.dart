import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/events/donation/donation_page_model.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/stripe/paywall_config_model.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/background_sounds/background_sounds_notifier.dart';
import 'package:medito/providers/donation/donation_page_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/review_service_provider.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/providers/stripe/payment_service_provider.dart';
import 'package:medito/services/review_service.dart';
import 'package:medito/views/home/previews/home_previews.dart';
import 'package:medito/views/player/player_view.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/firebase_analytics_test_helper.dart';
import '../../../helpers/firebase_test_helper.dart';

final _synced = timerPlaybackRequest(
  mode: TimerMode.countdown,
  duration: const Duration(minutes: 20),
  filePath: '/tmp/timer.wav',
  title: 'Temporizador',
  seed: 42,
  runId: 'run-1',
  prepMs: 30000,
).copyWith(timerSyncAnchorServerMs: 1700000000000);

/// El inicio queda esperando, como cuando el reproductor aún no llega al
/// punto real de inicio.
class _WaitingPlayer extends PlayerProvider {
  _WaitingPlayer() : super(useAndroidAudio: true);

  final _loaded = Completer<void>();
  int stops = 0;
  final closes = <String>[];

  @override
  PlaybackRequest? build() => _synced;

  @override
  Future<void> play(PlaybackRequest request) => _loaded.future;

  @override
  void stop() => stops++;

  @override
  void setSpeed(double speed) {}

  /// Otra corrida toma el reproductor.
  void takeOver(PlaybackRequest other) => state = other;

  @override
  Future<TimerRunCloseResult?> closeTimer({
    required String runId,
    bool save = true,
  }) async {
    closes.add(runId);
    return null;
  }
}

class _CountingBackgroundSounds extends BackgroundSoundsNotifier {
  int stops = 0;

  @override
  void stopBackgroundSound() => stops++;

  @override
  void playBackgroundSoundFromPref() {}
}

class _Stats extends StatsNotifier {
  @override
  Future<LocalAllStats> build() async => previewStats;
}

class _Review implements ReviewService {
  @override
  Future<void> checkAndRequestReview() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => 0,
    );
    await FirebaseTestHelper.initializeFirebaseForTest();
    FirebaseAnalyticsTestHelper.setupFirebaseAnalyticsMocks();
  });

  late _CountingBackgroundSounds sounds;

  Future<_WaitingPlayer> pumpPlayer(WidgetTester tester) async {
    final player = _WaitingPlayer();
    sounds = _CountingBackgroundSounds();
    await tester.pumpWidget(
      PreviewShell(
        prefs: prefsDark,
        overrides: [
          playerProvider.overrideWith(() => player),
          audioStateProvider.overrideWith(AudioStateNotifier.new),
          backgroundSoundsNotifierProvider.overrideWith(() => sounds),
          statsProvider.overrideWith(_Stats.new),
          endScreenPaywallConfigProvider.overrideWith(
            (ref) => Completer<PaywallConfigModel>().future,
          ),
          reviewServiceProvider.overrideWithValue(_Review()),
          meProvider.overrideWith(
            (ref) async => const MeModel(id: 'test-user'),
          ),
          fetchDonationPageProvider.overrideWith(
            (ref) async => const DonationPageModel(
              title: 'Keep meditation free',
              text: 'Your support keeps Medito free.',
              buttons: [],
            ),
          ),
        ],
        child: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PlayerView()),
                ),
                child: const Text('sala'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('sala'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PlayerView), findsOneWidget);
    return player;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('la corrida propia venció: se cierra sin pantalla final, sin '
      'aviso de error y sin otra parada', (tester) async {
    final player = await pumpPlayer(tester);
    player.timerSyncExpired.value = 'run-1';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(PlayerView), findsNothing);
    expect(find.text('sala'), findsOneWidget);
    expect(player.stops, 0);
    expect(player.closes, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    await finish(tester);
  });

  testWidgets('el aviso de otra corrida no cierra la pantalla', (tester) async {
    final player = await pumpPlayer(tester);
    player.timerSyncExpired.value = 'otra';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PlayerView), findsOneWidget);
    await finish(tester);
  });

  testWidgets('si otra corrida ya tomó el reproductor, el aviso solo quita '
      'esta pantalla y no toca su sonido (CM-2C-05)', (tester) async {
    final player = await pumpPlayer(tester);
    final soundStops = sounds.stops;
    player.takeOver(
      timerPlaybackRequest(
        mode: TimerMode.countdown,
        duration: const Duration(minutes: 5),
        filePath: '/tmp/otro.wav',
        title: 'Otro',
        runId: 'run-2',
      ),
    );
    await tester.pump();
    player.timerSyncExpired.value = 'run-1';
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(PlayerView), findsNothing);
    expect(sounds.stops, soundStops);
    expect(player.stops, 0);
    await finish(tester);
  });
}
