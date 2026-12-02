import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_lists_provider.dart';
import 'package:medito/providers/social/social_pending_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';

import '../../views/social/fake_social_repository.dart';

void main() {
  late FakeSocialRepository repository;
  late TestClock clock;
  late ProviderContainer container;

  Future<ProviderContainer> makeContainer({
    Map<String, Object> prefs = const {},
  }) async {
    final c = ProviderContainer(
      overrides: await socialOverrides(
        repository: repository,
        clock: clock,
        prefs: prefs,
      ),
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  SocialPendingItem pending(
    String key, {
    SocialPendingKind kind = SocialPendingKind.post,
    String? parentId,
    DateTime? at,
  }) => SocialPendingItem(
    clientKey: key,
    kind: kind,
    body: 'Hola comunidad',
    parentId: parentId,
    firstAttemptAt: at ?? clock.now,
  );

  setUp(() async {
    repository = FakeSocialRepository();
    clock = TestClock();
    container = await makeContainer();
  });

  group('generación social (CM-36, CM-48)', () {
    test('un perfil que llega después de salir no vuelve a aparecer', () async {
      repository.profile = const SocialProfile(registered: false);
      final sub = container.listen(socialProfileProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(socialProfileProvider.future);

      repository.gates['register'] = Completer<void>();
      final registering = container
          .read(socialProfileProvider.notifier)
          .register(name: 'Ana López', acceptRules: true);
      await pumpEventQueue();

      // Se borra lo social mientras la respuesta sigue en camino.
      repository.profile = const SocialProfile(registered: false);
      repository.registerResult = const SocialProfile(
        registered: true,
        name: 'Ana López',
      );
      await container.read(socialGenerationProvider.notifier).clearAll();
      repository.gates['register']!.complete();
      await registering;

      final profile = await container.read(socialProfileProvider.future);
      expect(profile.registered, isFalse);
      expect(profile.name, isNull);
    });

    test('una lista que responde tarde se descarta tras el cambio', () async {
      repository.posts = [post('p-vieja')];
      repository.gates['fetchPosts'] = Completer<void>();
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();

      container.read(socialGenerationProvider.notifier).bump();
      repository.posts = [post('p-nueva')];
      repository.gates['fetchPosts']!.complete();

      final feed = await container.read(wallFeedProvider.future);
      expect(feed.items.map((p) => p.id), ['p-nueva']);
    });

    test('otra cuenta en meProvider sube la generación', () async {
      // La puerta, el centro y la entrada de Explorar observan el perfil.
      final sub = container.listen(socialProfileProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(socialProfileProvider.future);
      final before = container.read(socialGenerationProvider);

      container.read(testAccountProvider.notifier).set('account-2');
      await pumpEventQueue();

      expect(container.read(socialGenerationProvider), before + 1);
    });

    test('clearAll borra los pendientes guardados', () async {
      final item = pending('k1');
      container = await makeContainer(
        prefs: {
          SharedPreferenceConstants.socialPendingItems: jsonEncode([
            item.toJson(),
          ]),
        },
      );
      expect(container.read(socialPendingProvider), hasLength(1));

      await container.read(socialGenerationProvider.notifier).clearAll();

      expect(container.read(socialPendingProvider), isEmpty);
      expect(
        container
            .read(sharedPreferencesProvider)
            .getString(SharedPreferenceConstants.socialPendingItems),
        isNull,
      );
    });

    test(
      'un envío que termina tras el cambio no queda ni se muestra',
      () async {
        final sub = container.listen(wallFeedProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(wallFeedProvider.future);

        repository.gates['createPost'] = Completer<void>();
        repository.errors['createPost'] = const NetworkConnectionError();
        final sending = container
            .read(socialActionsProvider)
            .send(pending('k1'));
        await pumpEventQueue();
        container.read(socialGenerationProvider.notifier).bump();
        repository.gates['createPost']!.complete();

        final result = await sending;
        expect(result.status, SocialSendStatus.discarded);
        expect(container.read(socialPendingProvider), isEmpty);
      },
    );
  });

  group('envíos con llave (CM-45)', () {
    test('sin red queda pendiente y el reintento usa la misma llave', () async {
      repository.errors['createPost'] = const NetworkConnectionError();
      final actions = container.read(socialActionsProvider);

      final first = await actions.send(pending('k1'));
      expect(first.status, SocialSendStatus.pending);
      expect(container.read(socialPendingProvider).single.clientKey, 'k1');
      final saved = container
          .read(sharedPreferencesProvider)
          .getString(SharedPreferenceConstants.socialPendingItems);
      expect(saved, contains('k1'));

      repository.errors.remove('createPost');
      clock.now = clock.now.add(const Duration(hours: 23));
      final retry = await actions.send(
        container.read(socialPendingProvider).single,
      );
      expect(retry.status, SocialSendStatus.sent);
      expect(container.read(socialPendingProvider), isEmpty);
      expect(
        repository.sent
            .where((s) => s.method == 'createPost')
            .map((s) => s.args['clientKey']),
        ['k1', 'k1'],
      );
    });

    test('a las 24 horas ya no se manda la llave', () async {
      repository.errors['createPost'] = const TimeoutError();
      final actions = container.read(socialActionsProvider);
      await actions.send(pending('k1'));

      clock.now = clock.now.add(const Duration(hours: 24));
      final result = await actions.send(
        container.read(socialPendingProvider).single,
      );

      expect(result.status, SocialSendStatus.expired);
      expect(repository.count('createPost'), 1);
      // Sigue en la lista para copiar el texto o descartarlo.
      expect(container.read(socialPendingProvider), hasLength(1));
      actions.discardPending('k1');
      expect(container.read(socialPendingProvider), isEmpty);
    });

    test('un rechazo con motivo no se guarda como pendiente', () async {
      repository.errors['createPost'] = const ApiRejectedError(
        statusCode: 422,
        code: 'blocked_word',
      );
      final result = await container
          .read(socialActionsProvider)
          .send(pending('k1'));
      expect(result.status, SocialSendStatus.rejected);
      expect(result.error!.code, 'blocked_word');
      expect(container.read(socialPendingProvider), isEmpty);
    });

    test('el reintento de algo ya borrado no lo recrea', () async {
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);
      repository.createOverride = const SocialReplayDeleted<Object>();

      final result = await container
          .read(socialActionsProvider)
          .send(pending('k1'));

      expect(result.status, SocialSendStatus.replayDeleted);
      expect(container.read(wallFeedProvider).value!.items, isEmpty);
    });

    test('lo publicado aparece arriba del muro sin recargar', () async {
      repository.posts = [post('p1')];
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);

      await container.read(socialActionsProvider).send(pending('k1'));

      final ids = container
          .read(wallFeedProvider)
          .value!
          .items
          .map((p) => p.id);
      expect(ids, ['new-k1', 'p1']);
      expect(repository.count('fetchPosts'), 1);
    });

    test('un comentario nuevo suma uno al conteo de la publicación', () async {
      repository.posts = [post('p1', comments: 2)];
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);

      await container
          .read(socialActionsProvider)
          .send(pending('k1', kind: SocialPendingKind.comment, parentId: 'p1'));

      expect(
        container.read(wallFeedProvider).value!.items.single.commentCount,
        3,
      );
    });
  });

  group('«Gracias» al instante', () {
    test(
      'cambia antes de la respuesta y toma el conteo del servidor',
      () async {
        repository.posts = [post('p1', reactions: 4)];
        final sub = container.listen(wallFeedProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(wallFeedProvider.future);

        repository.gates['setReaction'] = Completer<void>();
        repository.reactionResult = (count: 7, mine: true);
        final toggling = container
            .read(socialActionsProvider)
            .toggleReaction(
              container.read(wallFeedProvider).value!.items.single,
            );
        await pumpEventQueue();
        var current = container.read(wallFeedProvider).value!.items.single;
        expect(current.reactedByMe, isTrue);
        expect(current.reactionCount, 5);

        repository.gates['setReaction']!.complete();
        await toggling;
        current = container.read(wallFeedProvider).value!.items.single;
        expect(current.reactionCount, 7);
      },
    );

    test('si falla regresa como estaba', () async {
      repository.posts = [post('p1', reactions: 4)];
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);
      repository.errors['setReaction'] = const NetworkConnectionError();

      await expectLater(
        container
            .read(socialActionsProvider)
            .toggleReaction(
              container.read(wallFeedProvider).value!.items.single,
            ),
        throwsA(isA<NetworkConnectionError>()),
      );
      final current = container.read(wallFeedProvider).value!.items.single;
      expect(current.reactedByMe, isFalse);
      expect(current.reactionCount, 4);
    });
  });

  group('bloqueos (CM-16, CM-35)', () {
    test('bloquear recarga el muro y las intenciones abiertas', () async {
      repository.posts = [post('p1')];
      const query = (kind: IntentionKind.intention, mine: false);
      final wall = container.listen(wallFeedProvider, (_, _) {});
      final intentions = container.listen(
        intentionsFeedProvider(query),
        (_, _) {},
      );
      addTearDown(wall.close);
      addTearDown(intentions.close);
      await container.read(wallFeedProvider.future);
      await container.read(intentionsFeedProvider(query).future);
      final epoch = container.read(socialBlockEpochProvider);

      repository.posts = [];
      await container.read(socialActionsProvider).setBlock('u-p1', on: true);

      expect(container.read(socialBlockEpochProvider), epoch + 1);
      expect(await container.read(wallFeedProvider.future), isA<Object>());
      expect(container.read(wallFeedProvider).value!.items, isEmpty);
      await container.read(intentionsFeedProvider(query).future);
      expect(repository.count('fetchPosts'), 2);
      expect(repository.count('fetchIntentions'), 2);
    });
  });

  group('perfil', () {
    test('refreshIfStale pregunta a lo más una vez por minuto', () async {
      await container.read(socialProfileProvider.future);
      final notifier = container.read(socialProfileProvider.notifier);

      notifier.refreshIfStale();
      await container.read(socialProfileProvider.future);
      expect(repository.count('fetchMe'), 1);

      clock.now = clock.now.add(const Duration(seconds: 61));
      notifier.refreshIfStale();
      await container.read(socialProfileProvider.future);
      expect(repository.count('fetchMe'), 2);
    });

    test(
      'salir de la comunidad borra lo social y vuelve a preguntar',
      () async {
        await container.read(socialProfileProvider.future);
        final generation = container.read(socialGenerationProvider);
        repository.profile = const SocialProfile(registered: false);

        await container.read(socialProfileProvider.notifier).leave();

        expect(repository.count('leave'), 1);
        expect(container.read(socialGenerationProvider), generation + 1);
        final profile = await container.read(socialProfileProvider.future);
        expect(profile.registered, isFalse);
      },
    );
  });
}
