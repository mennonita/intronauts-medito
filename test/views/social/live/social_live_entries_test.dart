import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';
import 'package:medito/views/social/social_hub_view.dart';
import 'package:medito/views/social/social_live_entries.dart';

import '../fake_social_repository.dart';
import 'fake_social_sessions_repository.dart';

final l10n = lookupAppLocalizations(const Locale('es'));

SocialSession _session(
  String id,
  Duration fromStart, {
  bool cancelled = false,
}) => SocialSession(
  id: id,
  title: 'Sesión $id',
  startsAt: kSessionStart.add(fromStart),
  endsAt: kSessionStart.add(fromStart + const Duration(minutes: 20)),
  phase: SocialSessionPhase.upcoming,
  cancelled: cancelled,
);

void main() {
  test('la próxima sesión: ni canceladas ni terminadas, la más cercana', () {
    final now = kSessionStart.millisecondsSinceEpoch;
    final next = nextSocialSession([
      _session('vieja', const Duration(hours: -2)),
      _session('cancelada', const Duration(minutes: 10), cancelled: true),
      _session('luego', const Duration(days: 2)),
      _session('pronto', const Duration(hours: 3)),
    ], now);
    expect(next?.id, 'pronto');
    expect(nextSocialSession(const [], now), isNull);
  });

  Future<void> pumpTile(WidgetTester tester, Duration beforeStart) async {
    final binding = tester.binding;
    final clock = ServerClock(
      monotonicMs: () => binding.clock.now().millisecondsSinceEpoch,
    );
    final server = FakeSocialSessionsRepository(
      clock: clock,
      serverStartMs:
          kSessionStart.millisecondsSinceEpoch - beforeStart.inMilliseconds,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serverClockProvider.overrideWithValue(clock),
          socialSessionsRepositoryProvider.overrideWithValue(server),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) =>
                  SocialLiveEntries.sessionsSubtitle(context, ref) ??
                  const Text('general'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('Comunidad muestra la próxima sesión aunque su sala no abra '
      '(CM-2C-23)', (tester) async {
    await pumpTile(tester, const Duration(hours: 5));
    expect(find.text('Sesión de la tarde'), findsOneWidget);
    expect(find.text('general'), findsNothing);
    expect(find.text(l10n.socialLiveSessionPhaseLobby), findsNothing);
  });

  testWidgets('con la sala abierta lo dice', (tester) async {
    await pumpTile(tester, const Duration(minutes: 5));
    expect(find.text('Sesión de la tarde'), findsOneWidget);
    expect(find.text(l10n.socialLiveSessionPhaseLobby), findsOneWidget);
  });

  testWidgets('sin sesiones por venir queda el subtítulo general', (
    tester,
  ) async {
    await pumpTile(tester, const Duration(hours: -2));
    expect(find.text('general'), findsOneWidget);
  });

  testWidgets('Comunidad pide las sesiones por su cuenta: al abrir, cada '
      '60 s y al regresar de otra pantalla (CM-2C-R3-06)', (tester) async {
    final binding = tester.binding;
    final clock = ServerClock(
      monotonicMs: () => binding.clock.now().millisecondsSinceEpoch,
    );
    final server = FakeSocialSessionsRepository(
      clock: clock,
      serverStartMs:
          kSessionStart.millisecondsSinceEpoch -
          const Duration(hours: 5).inMilliseconds,
    );
    int lists() => server.calls.where((call) => call == 'GET list').length;
    await tester.pumpWidget(
      await socialTestApp(
        repository: FakeSocialRepository(),
        overrides: [
          serverClockProvider.overrideWithValue(clock),
          socialSessionsRepositoryProvider.overrideWithValue(server),
        ],
        child: const SocialHubView(),
      ),
    );
    await tester.pumpAndSettle();
    final opened = lists();
    expect(opened, greaterThanOrEqualTo(1));
    expect(find.text('Sesión de la tarde'), findsOneWidget);
    // Una sesión que se programa después aparece sin abrir «Meditar juntos».
    server.session = SocialSession(
      id: 's2',
      title: 'Sesión nueva',
      startsAt: kSessionStart,
      endsAt: kSessionStart.add(const Duration(minutes: 20)),
      phase: SocialSessionPhase.upcoming,
    );
    await tester.pump(SocialHubView.sessionsRefreshInterval);
    await tester.pump();
    expect(lists(), opened + 1);
    expect(find.text('Sesión nueva'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
