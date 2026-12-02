import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/views/community/community_explore_entries.dart';
import 'package:medito/views/social/social_explore_tile.dart';
import 'package:medito/views/social/social_gate.dart';
import 'package:medito/views/social/live/social_sessions_view.dart';
import 'package:medito/views/social/social_hub_view.dart';
import 'package:medito/views/social/social_profile_view.dart';

import 'fake_social_repository.dart';

const _hubKeys = {
  'feed': 'social_hub_wall',
  'groups': 'social_hub_groups',
  'sessions': 'social_hub_sessions',
  'questions': 'social_hub_questions',
  'intentions': 'social_hub_intentions',
};

void main() {
  late FakeSocialRepository repository;
  late TestClock clock;

  setUp(() {
    repository = FakeSocialRepository();
    clock = TestClock();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    CommunityFeatures? features,
  }) async {
    // Llave nueva: cada llamada arma un contenedor de proveedores nuevo.
    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: features == null
            ? await socialTestApp(
                repository: repository,
                clock: clock,
                child: child,
              )
            : await socialTestApp(
                repository: repository,
                clock: clock,
                features: features,
                child: child,
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('entrada en Explorar', () {
    const explore = Scaffold(
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [CommunityExploreEntries()],
      ),
    );

    testWidgets('sin banderas sociales no aparece', (tester) async {
      await pump(
        tester,
        explore,
        features: const CommunityFeatures(events: true),
      );
      expect(
        find.byKey(const ValueKey('community_entry_social')),
        findsNothing,
      );
      expect(repository.count('fetchMe'), 0);
    });

    testWidgets('con una bandera aparece; el punto sale con novedades', (
      tester,
    ) async {
      repository.profile = const SocialProfile(
        registered: true,
        name: 'Ana López',
        unreadGroups: 1,
      );
      await pump(
        tester,
        explore,
        features: const CommunityFeatures(questions: true),
      );
      expect(
        find.byKey(const ValueKey('community_entry_social')),
        findsOneWidget,
      );
      final badge = tester.widget<Badge>(
        find.byKey(const ValueKey('community_entry_social_badge')),
      );
      expect(badge.isLabelVisible, isTrue);
    });

    testWidgets('sin novedades no hay punto', (tester) async {
      await pump(tester, explore);
      final badge = tester.widget<Badge>(
        find.byKey(const ValueKey('community_entry_social_badge')),
      );
      expect(badge.isLabelVisible, isFalse);
    });

    testWidgets('volver a Explorar o a la app refresca, a lo más cada minuto', (
      tester,
    ) async {
      await pump(tester, explore);
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(const ValueKey('community_entry_social'))),
      );
      expect(repository.count('fetchMe'), 1);

      container.read(mainTabIndexProvider.notifier).select(kExploreTabIndex);
      await tester.pumpAndSettle();
      expect(repository.count('fetchMe'), 1);

      clock.now = clock.now.add(const Duration(minutes: 2));
      container.read(mainTabIndexProvider.notifier).select(0);
      container.read(mainTabIndexProvider.notifier).select(kExploreTabIndex);
      await tester.pumpAndSettle();
      expect(repository.count('fetchMe'), 2);

      clock.now = clock.now.add(const Duration(minutes: 2));
      container.read(appResumeCountProvider.notifier).markResumed();
      await tester.pumpAndSettle();
      expect(repository.count('fetchMe'), 3);
    });
  });

  testWidgets('CM-75: al volver de Comunidad a Explorar se revisa el punto', (
    tester,
  ) async {
    await pump(
      tester,
      const Scaffold(
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CommunityExploreEntries()],
        ),
      ),
    );
    expect(repository.count('fetchMe'), 1);
    await tester.tap(find.byKey(const ValueKey('community_entry_social')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('social_hub')), findsOneWidget);
    expect(repository.count('fetchMe'), 1);

    repository.profile = const SocialProfile(
      registered: true,
      name: 'Ana López',
      answeredUnseen: 1,
    );
    clock.now = clock.now.add(const Duration(minutes: 2));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(repository.count('fetchMe'), 2);
    final badge = tester.widget<Badge>(
      find.byKey(const ValueKey('community_entry_social_badge')),
    );
    expect(badge.isLabelVisible, isTrue);
  });

  group('centro de comunidad', () {
    testWidgets('cada bandera muestra solo su sección', (tester) async {
      for (final flag in _hubKeys.keys) {
        await pump(
          tester,
          const SocialHubView(),
          features: CommunityFeatures.fromJson({flag: true}),
        );
        for (final entry in _hubKeys.entries) {
          expect(
            find.byKey(ValueKey(entry.value)),
            entry.key == flag ? findsOneWidget : findsNothing,
            reason: 'bandera $flag, entrada ${entry.value}',
          );
        }
        expect(
          find.byKey(const ValueKey('social_hub_profile')),
          findsOneWidget,
        );
      }
    });

    testWidgets('«Meditar juntos» abre sin pedir nombre', (tester) async {
      repository.profile = const SocialProfile(registered: false);
      await pump(tester, const SocialHubView());
      await tester.tap(find.byKey(const ValueKey('social_hub_sessions')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('social_name_setup')), findsNothing);
      expect(find.byType(SocialSessionsView), findsOneWidget);
    });

    testWidgets('el muro pide nombre a quien no se ha registrado', (
      tester,
    ) async {
      repository.profile = const SocialProfile(registered: false);
      await pump(tester, const SocialHubView());
      await tester.tap(find.byKey(const ValueKey('social_hub_wall')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('social_name_setup')), findsOneWidget);
    });

    testWidgets('puntos en grupos sin leer y sala abierta', (tester) async {
      repository.profile = SocialProfile(
        registered: true,
        name: 'Ana López',
        unreadGroups: 3,
        liveSession: SocialLiveSession(
          id: 's1',
          title: 'Meditación del jueves',
          startsAt: kSocialNow,
          endsAt: kSocialNow.add(const Duration(minutes: 20)),
          phase: 'lobby',
        ),
      );
      await pump(tester, const SocialHubView());
      Badge badgeOf(String key) => tester.widget<Badge>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Badge),
        ),
      );
      expect(badgeOf('social_hub_groups').isLabelVisible, isTrue);
      expect(badgeOf('social_hub_sessions').isLabelVisible, isTrue);
      expect(badgeOf('social_hub_questions').isLabelVisible, isFalse);
      expect(find.text('Meditación del jueves'), findsOneWidget);
    });
  });

  group('mi perfil', () {
    testWidgets('muestra nombre, código y desbloquea', (tester) async {
      repository.blocks = [
        const BlockedMember(userId: 'u9', name: 'Juan Pérez'),
      ];
      await pump(tester, const SocialProfileView());
      expect(find.text('Persona de Prueba'), findsWidgets);
      expect(find.byKey(const ValueKey('social_member_code')), findsOneWidget);
      expect(find.textContaining('ABCD2345'), findsOneWidget);
      expect(find.byKey(const ValueKey('social_blocked_u9')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('social_unblock_u9')));
      await tester.pumpAndSettle();
      expect(repository.sent.firstWhere((s) => s.method == 'setBlock').args, {
        'userId': 'u9',
        'on': false,
      });
      expect(find.byKey(const ValueKey('social_blocked_u9')), findsNothing);
      expect(repository.count('fetchBlocks'), 2);
    });

    testWidgets('salir pide confirmación y llama a DELETE /me', (tester) async {
      await tester.pumpWidget(
        await socialTestApp(
          repository: repository,
          clock: clock,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SocialProfileView()),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('social_leave')));
      await tester.tap(find.byKey(const ValueKey('social_leave')));
      await tester.pumpAndSettle();
      repository.profile = const SocialProfile(registered: false);
      await tester.tap(find.byKey(const ValueKey('social_leave_confirm')));
      await tester.pumpAndSettle();

      expect(repository.count('leave'), 1);
      expect(find.byKey(const ValueKey('social_profile')), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });

  Future<void> openProfileRoute(WidgetTester tester) async {
    await tester.pumpWidget(
      await socialTestApp(
        repository: repository,
        clock: clock,
        child: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SocialGate(
                    title: 'Mi perfil',
                    builder: (_) => const SocialProfileView(),
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('CM-71: una persona expulsada puede salir y borrar lo suyo', (
    tester,
  ) async {
    repository.profile = const SocialProfile(
      registered: true,
      name: 'Ana López',
      sanction: SocialSanction(kind: SocialSanctionKind.banned),
    );
    await openProfileRoute(tester);
    expect(find.byKey(const ValueKey('social_banned')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_profile')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('social_leave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_leave_confirm')));
    await tester.pumpAndSettle();

    expect(repository.count('leave'), 1);
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('CM-73: una salida lenta solo cierra su propia pantalla', (
    tester,
  ) async {
    await openProfileRoute(tester);
    repository.gates['leave'] = Completer<void>();
    await tester.ensureVisible(find.byKey(const ValueKey('social_leave')));
    await tester.tap(find.byKey(const ValueKey('social_leave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_leave_confirm')));
    await tester.pump();

    // Mientras tanto la persona abre otra pantalla encima.
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('otra pantalla')),
          ),
        );
    await tester.pumpAndSettle();
    repository.profile = const SocialProfile(registered: false);
    repository.gates['leave']!.complete();
    await tester.pumpAndSettle();

    expect(find.text('otra pantalla'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    // Debajo ya no está el perfil: se cerró solo esa pantalla.
    expect(find.text('abrir'), findsOneWidget);
  });
}
