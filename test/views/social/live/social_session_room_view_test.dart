import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/background_sounds/background_sounds_model.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/timer/timer_bell_settings.dart';
import 'package:medito/models/timer/timer_house_content.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/timer/timer_content_provider.dart';
import 'package:medito/repositories/background_sounds/background_sounds_repository.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/src/audio_pigeon.g.dart' as pigeon;
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/social/live/social_session_room_view.dart';
import 'package:medito/views/timer/timer_view.dart';

import '../../../helpers/firebase_analytics_test_helper.dart';
import '../../../helpers/firebase_test_helper.dart';
import 'fake_social_sessions_repository.dart';

final l10n = lookupAppLocalizations(const Locale('es'));

/// Reproductor falso con los avisos reales de PlayerProvider
/// (`timerSyncExpired`, `timerStartFailed`).
class _FakePlayer extends PlayerProvider {
  _FakePlayer() : super(useAndroidAudio: false);

  String? reserved;
  final prepared = <PlaybackRequest>[];
  final played = <PlaybackRequest>[];
  int stops = 0;

  @override
  PlaybackRequest? build() => null;

  @override
  String get statsOwnerId => 'dueño-1';

  @override
  bool get hasActiveSession => reserved != null;

  @override
  bool reserveStart(String runId) {
    if (runId.isEmpty || hasActiveSession) return false;
    reserved = runId;
    return true;
  }

  @override
  bool isReserved(String runId) => runId.isNotEmpty && reserved == runId;

  @override
  void releaseStart(String runId) {
    if (reserved == runId) reserved = null;
  }

  @override
  void prepare(PlaybackRequest request) {
    prepared.add(request);
    state = request;
  }

  @override
  Future<void> play(PlaybackRequest request) async => played.add(request);

  @override
  void stop() => stops++;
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

/// Hace lo que PlayerView: reproduce la solicitud preparada y, si el
/// reproductor avisa que esa corrida venció, se cierra sin pantalla final.
class _FakePlayerPage extends ConsumerStatefulWidget {
  const _FakePlayerPage();

  @override
  ConsumerState<_FakePlayerPage> createState() => _FakePlayerPageState();
}

class _FakePlayerPageState extends ConsumerState<_FakePlayerPage> {
  late final PlaybackRequest? _request = ref.read(playerProvider);
  late final ValueNotifier<String?> _expired;

  @override
  void initState() {
    super.initState();
    final player = ref.read(playerProvider.notifier);
    final request = _request;
    if (request != null) unawaited(player.play(request));
    _expired = player.timerSyncExpired..addListener(_onExpired);
  }

  void _onExpired() {
    if (_expired.value == _request?.timerRunId && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _expired.removeListener(_onExpired);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Text('pantalla-del-reproductor'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await FirebaseTestHelper.initializeFirebaseForTest();
    FirebaseAnalyticsTestHelper.setupFirebaseAnalyticsMocks();
  });

  late _FakePlayer player;
  late FakeSocialSessionsRepository server;
  late ProviderContainer container;

  setUp(() {
    TimerView.prepareTimerFile = (_) async => '/tmp/medito_timer_prueba.wav';
    TimerView.playerPageBuilder = (_) => const _FakePlayerPage();
  });

  tearDown(() {
    TimerView.prepareTimerFile = (duration) async => '';
  });

  /// Abre la sala con el servidor [beforeStart] antes del inicio.
  Future<void> pumpRoom(WidgetTester tester, Duration beforeStart) async {
    player = _FakePlayer();
    final binding = tester.binding;
    final clock = ServerClock(
      monotonicMs: () => binding.clock.now().millisecondsSinceEpoch,
    );
    server = FakeSocialSessionsRepository(
      clock: clock,
      serverStartMs:
          kSessionStart.millisecondsSinceEpoch - beforeStart.inMilliseconds,
    );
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
          socialSessionsRepositoryProvider.overrideWithValue(server),
        ],
        child: const SocialSessionRoomView(sessionId: 's1'),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(SocialSessionRoomView)),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> seconds(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Sale de la sala para que su reloj se detenga antes de acabar la prueba.
  Future<void> closeRoom(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('sala de espera: cuenta regresiva y personas esperando', (
    tester,
  ) async {
    await pumpRoom(tester, const Duration(minutes: 5));
    await seconds(tester, 1);
    expect(find.text(l10n.socialLiveSessionStartsIn('4:59')), findsOneWidget);
    expect(find.text(l10n.socialLiveSessionWaiting(3)), findsOneWidget);
    expect(find.text(l10n.socialLiveSessionLobbyHint), findsOneWidget);
    expect(server.calls, ['GET', 'POST foreground open']);
    // Cada entrada es un UUIDv7.
    expect(
      server.heartbeats.single.entryId,
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab]')),
    );
    await closeRoom(tester);
    // Salir de la sala suelta el lugar.
    expect(server.leaves, hasLength(1));
  });

  testWidgets('una sesión cancelada lo avisa en la sala abierta', (
    tester,
  ) async {
    await pumpRoom(tester, const Duration(minutes: 5));
    await seconds(tester, 1);
    server.cancelled = true;
    await seconds(tester, 15);
    expect(find.text(l10n.socialLiveSessionCancelled), findsOneWidget);
    await closeRoom(tester);
  });

  testWidgets('a 10 s del inicio se abre el temporizador con la ventana del '
      'grupo; `sitting` sale cuando el audio avanza', (tester) async {
    await pumpRoom(tester, const Duration(seconds: 25));
    await seconds(tester, 16);
    expect(server.calls.where((c) => c.contains('handoff')), hasLength(1));
    await tester.pump();
    await tester.pump();
    expect(find.text('pantalla-del-reproductor'), findsOneWidget);

    final request = player.prepared.single;
    expect(player.played.single, request);
    expect(
      request.timerSyncAnchorServerMs,
      kSessionStart.millisecondsSinceEpoch,
    );
    expect(request.timerPrepMs, 30000);
    expect(request.plannedDurationMs, 20 * 60 * 1000);
    expect(request.timerExtraTime, isFalse);
    expect(request.timerStageDurationsMs, isEmpty);
    // Solo las campanas de inicio y de cierre de la persona.
    expect(
      request.timerBellCues!.map((cue) => cue.kind).toSet(),
      everyElement(anyOf(TimerBellKind.start, TimerBellKind.end)),
    );
    expect(posts(server).where((c) => c.contains('sitting')), isEmpty);

    void report(int position, {bool playing = true}) => container
        .read(audioStateProvider.notifier)
        .updatePlaybackState(
          pigeon.PlaybackState(
            isPlaying: playing,
            isBuffering: false,
            isSeeking: false,
            isCompleted: false,
            position: position,
            duration: request.duration,
            speed: pigeon.Speed(speed: 1),
            volume: 100,
            track: pigeon.Track(
              id: request.trackId,
              title: request.title,
              fileId: request.fileId,
              description: '',
              imageUrl: '',
            ),
            runId: request.timerRunId,
          ),
        );
    // `playing` con la posición del salto, y el salto mismo: no cuentan.
    report(0);
    await tester.pump();
    report(21000);
    await tester.pump();
    report(21000);
    await tester.pump();
    expect(posts(server).where((c) => c.contains('sitting')), isEmpty);
    // Avance real.
    report(22000);
    await tester.pump();
    expect(posts(server).where((c) => c.contains('sitting')), hasLength(1));
    await closeRoom(tester);
  });

  testWidgets('una corrida que vence al arrancar cierra el reproductor, '
      'vuelve a la sala y suelta el lugar una sola vez (CM-60)', (
    tester,
  ) async {
    // Faltan 70 s: todavía alcanza a entrar, pero el reproductor llega al
    // punto de inicio con menos de 60 s por delante.
    await pumpRoom(tester, const Duration(minutes: -18, seconds: -50));
    await seconds(tester, 1);
    await tester.tap(find.text(l10n.socialLiveSessionJoinNow));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('pantalla-del-reproductor'), findsOneWidget);
    final runId = player.prepared.single.timerRunId;
    expect(server.leaves, isEmpty);

    player.timerSyncExpired.value = runId;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('pantalla-del-reproductor'), findsNothing);
    expect(find.byType(TimerView), findsNothing);
    expect(find.byType(SocialSessionRoomView), findsOneWidget);
    expect(find.text(l10n.socialLiveSessionEnded), findsOneWidget);
    expect(server.leaves, hasLength(1));
    // Ya no ofrece entrar ni vuelve a soltar el lugar.
    await seconds(tester, 20);
    expect(find.text(l10n.socialLiveSessionJoinNow), findsNothing);
    expect(player.stops, 0);
    await closeRoom(tester);
    expect(server.leaves, hasLength(1));
  });

  testWidgets('quien llega tarde ve hace cuánto empezó y «Unirme ahora»', (
    tester,
  ) async {
    await pumpRoom(tester, const Duration(minutes: -3));
    await seconds(tester, 1);
    expect(find.text(l10n.socialLiveSessionStartedAgo(3)), findsOneWidget);
    expect(posts(server), isEmpty);
    await tester.tap(find.text(l10n.socialLiveSessionJoinNow));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('pantalla-del-reproductor'), findsOneWidget);
    final request = player.prepared.single;
    // Entra tarde: el ancla se recorre y termina con el grupo.
    final endMs = kSessionStart
        .add(const Duration(minutes: 20))
        .millisecondsSinceEpoch;
    expect(request.timerSyncAnchorServerMs! + request.plannedDurationMs, endMs);
    expect(request.plannedDurationMs % 1000, 0);
    await closeRoom(tester);
  });

  testWidgets('si cambia la cuenta, la sala se cierra', (tester) async {
    await tester.pumpWidget(const SizedBox());
    player = _FakePlayer();
    final binding = tester.binding;
    final clock = ServerClock(
      monotonicMs: () => binding.clock.now().millisecondsSinceEpoch,
    );
    server = FakeSocialSessionsRepository(
      clock: clock,
      serverStartMs: kSessionStart.millisecondsSinceEpoch - 300000,
    );
    await tester.pumpWidget(
      PreviewShell(
        locale: const Locale('es'),
        prefs: prefsDark,
        overrides: [
          playerProvider.overrideWith(() => player),
          serverClockProvider.overrideWithValue(clock),
          socialSessionsRepositoryProvider.overrideWithValue(server),
        ],
        child: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const SocialSessionRoomView(sessionId: 's1'),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SocialSessionRoomView), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SocialSessionRoomView)),
    );
    container.read(socialGenerationProvider.notifier).bump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SocialSessionRoomView), findsNothing);
    await closeRoom(tester);
  });
}

List<String> posts(FakeSocialSessionsRepository server) => [
  for (final call in server.calls)
    if (call.startsWith('POST')) call,
];
