import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/providers/social/live/social_groups_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';

import '../../../views/social/live/fake_social_groups_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSocialGroupsRepository server;
  late ProviderContainer container;

  setUp(() async {
    server = FakeSocialGroupsRepository();
    container = ProviderContainer(
      overrides: await liveOverrides(groups: server),
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  Future<List<SocialGroup>> load() {
    container.listen(socialGroupsProvider, (_, _) {});
    return container.read(socialGroupsProvider.future);
  }

  List<String> ids() => [
    for (final g in container.read(socialGroupsProvider).value!) g.id,
  ];

  test('mis grupos primero; luego por actividad y por nombre', () {
    final sorted = sortSocialGroups([
      chatGroup('c', name: 'Zafu', joined: false),
      chatGroup('a', name: 'beta'),
      chatGroup('d', name: 'Alfa', joined: false),
      chatGroup('b', name: 'Reciente', lastMessageAt: DateTime.utc(2026, 12)),
      chatGroup('e', name: 'Alba'),
    ]);
    expect(sorted.map((g) => g.id), ['b', 'e', 'a', 'd', 'c']);
  });

  test('unirse y salir cambian la lista sin volver a pedirla', () async {
    server.groups = [
      chatGroup('g1'),
      chatGroup('g2', joined: false, members: 4),
    ];
    await load();
    final notifier = container.read(socialGroupsProvider.notifier);
    await notifier.join('g2');
    final joined = container
        .read(socialGroupsProvider)
        .value!
        .firstWhere((g) => g.id == 'g2');
    expect(joined.joined, true);
    expect(joined.memberCount, 5);

    await notifier.leave('g1');
    expect(ids(), ['g2', 'g1']);
    expect(server.count('fetchGroups'), 1);
  });

  test('un código incorrecto se lanza y no cambia nada', () async {
    server.groups = [chatGroup('g1', joined: false, needsCode: true)];
    await load();
    final notifier = container.read(socialGroupsProvider.notifier);
    await expectLater(
      notifier.join('g1', code: 'MAL'),
      throwsA(
        isA<ApiRejectedError>().having((e) => e.code, 'code', 'invalid_code'),
      ),
    );
    expect(container.read(socialGroupsProvider).value!.single.joined, false);
    await notifier.join('g1', code: 'LOTO');
    expect(container.read(socialGroupsProvider).value!.single.joined, true);
  });

  test('setUnread actualiza el contador de un grupo', () async {
    server.groups = [chatGroup('g1', unread: 4)];
    await load();
    container.read(socialGroupsProvider.notifier).setUnread('g1', 0);
    expect(container.read(socialGroupsProvider).value!.single.unreadCount, 0);
  });

  test('refresh conserva la lista si falla', () async {
    server.groups = [chatGroup('g1')];
    await load();
    server.errors['fetchGroups'] = Exception('sin red');
    await container.read(socialGroupsProvider.notifier).refresh();
    expect(ids(), ['g1']);
    server.errors.clear();
    server.groups = [chatGroup('g1'), chatGroup('g2')];
    await container.read(socialGroupsProvider.notifier).refresh();
    expect(ids(), ['g1', 'g2']);
  });

  test('un rechazo de acceso borra la lista guardada (CM-2C-11)', () async {
    server.groups = [chatGroup('g1')];
    await load();
    server.errors['fetchGroups'] = const ApiRejectedError(
      statusCode: 403,
      code: 'banned',
    );
    await container.read(socialGroupsProvider.notifier).refresh();
    final state = container.read(socialGroupsProvider);
    expect(state.hasError, true);
    expect(state.error, isA<ApiRejectedError>());
    expect(
      state.when(
        data: (_) => 'lista',
        error: (_, _) => 'aviso',
        loading: () => 'cargando',
      ),
      'aviso',
    );
    // Un contador que llega después no revive la lista vieja.
    container.read(socialGroupsProvider.notifier).setUnread('g1', 3);
    expect(container.read(socialGroupsProvider).hasError, true);
  });

  test('una respuesta de otra generación no cambia la lista', () async {
    server.groups = [chatGroup('g1', joined: false)];
    await load();
    final gate = server.gates['joinGroup'] = Completer<void>();
    final joining = container.read(socialGroupsProvider.notifier).join('g1');
    // Cambia la cuenta: la lista nueva viene vacía.
    server.groups = [];
    container.read(socialGenerationProvider.notifier).bump();
    await container.read(socialGroupsProvider.future);
    server.groups = [chatGroup('g1', joined: false)];
    gate.complete();
    await joining;
    expect(container.read(socialGroupsProvider).value, isEmpty);
  });
}
