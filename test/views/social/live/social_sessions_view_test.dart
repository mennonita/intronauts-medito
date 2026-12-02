import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/player/playback_request.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';
import 'package:medito/views/previews/preview_support.dart';
import 'package:medito/views/social/live/social_session_room_view.dart';
import 'package:medito/views/social/live/social_sessions_view.dart';

import '../../../helpers/firebase_analytics_test_helper.dart';
import '../../../helpers/firebase_test_helper.dart';
import 'fake_social_sessions_repository.dart';

final l10n = lookupAppLocalizations(const Locale('es'));

class _IdlePlayer extends PlayerProvider {
  _IdlePlayer() : super(useAndroidAudio: false);

  @override
  PlaybackRequest? build() => null;
}

/// Servidor con varias sesiones o ninguna.
class _ListRepository extends FakeSocialSessionsRepository {
  _ListRepository({
    required super.clock,
    required super.serverStartMs,
    this.others = const [],
    this.empty = false,
  });

  final List<SocialSession> others;
  final bool empty;

  @override
  Future<List<SocialSession>> fetchSessions() async {
    final current = await super.fetchSessions();
    return empty ? const [] : [...current, ...others];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await FirebaseTestHelper.initializeFirebaseForTest();
    FirebaseAnalyticsTestHelper.setupFirebaseAnalyticsMocks();
  });

  Future<_ListRepository> pumpList(
    WidgetTester tester, {
    Duration beforeStart = const Duration(minutes: 5),
    List<SocialSession> others = const [],
    bool empty = false,
  }) async {
    final binding = tester.binding;
    final clock = ServerClock(
      monotonicMs: () => binding.clock.now().millisecondsSinceEpoch,
    );
    final server = _ListRepository(
      clock: clock,
      serverStartMs:
          kSessionStart.millisecondsSinceEpoch - beforeStart.inMilliseconds,
      others: others,
      empty: empty,
    );
    await tester.pumpWidget(
      PreviewShell(
        locale: const Locale('es'),
        prefs: prefsDark,
        overrides: [
          playerProvider.overrideWith(_IdlePlayer.new),
          serverClockProvider.overrideWithValue(clock),
          socialSessionsRepositoryProvider.overrideWithValue(server),
        ],
        child: const SocialSessionsView(),
      ),
    );
    await tester.pump();
    await tester.pump();
    return server;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('la sesión abierta se resalta con su estado y cuántos esperan', (
    tester,
  ) async {
    final later = SocialSession(
      id: 's2',
      title: 'Sesión del domingo',
      startsAt: kSessionStart.add(const Duration(days: 4)),
      endsAt: kSessionStart.add(const Duration(days: 4, minutes: 30)),
      phase: SocialSessionPhase.upcoming,
    );
    await pumpList(tester, others: [later]);
    expect(find.text('Sesión de la tarde'), findsOneWidget);
    expect(find.text('Sesión del domingo'), findsOneWidget);
    expect(
      find.text(
        '${l10n.socialLiveSessionPhaseLobby} · '
        '${l10n.socialLiveSessionWaiting(3)}',
      ),
      findsOneWidget,
    );
    final open = tester.widget<Card>(
      find.byKey(const ValueKey('social_session_s1')),
    );
    final upcoming = tester.widget<Card>(
      find.byKey(const ValueKey('social_session_s2')),
    );
    expect(open.color, isNotNull);
    expect(upcoming.color, isNull);
    await close(tester);
  });

  testWidgets('en curso dice cuántos meditan', (tester) async {
    await pumpList(tester, beforeStart: const Duration(minutes: -2));
    final statusFinder = find.text(
      '${l10n.socialLiveSessionPhaseLive} · '
      '${l10n.socialLiveSessionSitting(3)}',
    );
    expect(statusFinder, findsOneWidget);

    // El texto usa el par de contraste del fondo resaltado.
    final scheme = Theme.of(tester.element(statusFinder)).colorScheme;
    final card = tester.widget<Card>(
      find.byKey(const ValueKey('social_session_s1')),
    );
    expect(card.color, scheme.primaryContainer);
    final tile = tester.widget<ListTile>(
      find.descendant(
        of: find.byKey(const ValueKey('social_session_s1')),
        matching: find.byType(ListTile),
      ),
    );
    expect(tile.textColor, scheme.onPrimaryContainer);
    expect(
      tester.widget<Text>(statusFinder).style?.color,
      scheme.onPrimaryContainer,
    );
    await close(tester);
  });

  testWidgets('sin sesiones muestra el aviso vacío', (tester) async {
    await pumpList(tester, empty: true);
    expect(find.byKey(const ValueKey('social_sessions_empty')), findsOneWidget);
    expect(find.text(l10n.socialLiveSessionsEmpty), findsOneWidget);
    await close(tester);
  });

  testWidgets('tocar una sesión abre su sala', (tester) async {
    final server = await pumpList(tester);
    await tester.tap(find.text('Sesión de la tarde'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SocialSessionRoomView), findsOneWidget);
    expect(server.calls, contains('POST foreground open'));
    await close(tester);
  });
}
