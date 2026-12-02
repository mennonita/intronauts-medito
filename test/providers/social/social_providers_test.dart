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
import 'package:shared_preferences/shared_preferences.dart';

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
    String? owner,
  }) => SocialPendingItem(
    clientKey: key,
    kind: kind,
    body: 'Hola comunidad',
    parentId: parentId,
    firstAttemptAt: at ?? clock.now,
    owner: owner,
  );

  String? savedPending() => container
      .read(sharedPreferencesProvider)
      .getString(SharedPreferenceConstants.socialPendingItems);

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
      final item = pending('k1', owner: 'account-1');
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

  group('revisión 1 (CM-64 a CM-75)', () {
    test(
      'CM-64: los pendientes de otra cuenta no se ven ni se reenvían',
      () async {
        final mine = pending('mio', owner: 'account-1');
        final other = pending('ajeno', owner: 'account-2');
        container = await makeContainer(
          prefs: {
            SharedPreferenceConstants.socialPendingItems: jsonEncode([
              mine.toJson(),
              other.toJson(),
            ]),
          },
        );
        expect(container.read(socialPendingProvider).map((i) => i.clientKey), [
          'mio',
        ]);

        final result = await container.read(socialActionsProvider).send(other);
        expect(result.status, SocialSendStatus.discarded);
        expect(repository.count('createPost'), 0);

        // Al cambiar de cuenta, los de la anterior desaparecen.
        container.read(testAccountProvider.notifier).set('account-2');
        expect(container.read(socialPendingProvider).map((i) => i.clientKey), [
          'ajeno',
        ]);
        // Sin cuenta confirmada no se muestra ninguno.
        container.read(testAccountProvider.notifier).set(null);
        expect(container.read(socialPendingProvider), isEmpty);
      },
    );

    test('CM-64: un envío fallido se guarda con su cuenta', () async {
      repository.errors['createPost'] = const NetworkConnectionError();
      await container.read(socialActionsProvider).send(pending('k1'));
      expect(container.read(socialPendingProvider).single.owner, 'account-1');
      expect(savedPending(), contains('"owner":"account-1"'));
    });

    test('CM-65: un envío que falla durante el borrado no regresa', () async {
      final sub = container.listen(socialPendingProvider, (_, _) {});
      addTearDown(sub.close);
      repository.gates['createPost'] = Completer<void>();
      repository.errors['createPost'] = const NetworkConnectionError();
      final sending = container.read(socialActionsProvider).send(pending('k1'));
      await pumpEventQueue();

      final clearing = container
          .read(socialGenerationProvider.notifier)
          .clearAll();
      repository.gates['createPost']!.complete();
      final result = await sending;
      await clearing;

      expect(result.status, SocialSendStatus.discarded);
      expect(container.read(socialPendingProvider), isEmpty);
      expect(savedPending(), isNull);
    });

    test('CM-66: «Cargar más» de antes de un bloqueo se descarta', () async {
      repository.posts = [post('p1')];
      repository.postsNextCursor = 'c2';
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);

      repository.gates['fetchPosts'] = Completer<void>();
      final loading = container.read(wallFeedProvider.notifier).loadMore();
      await pumpEventQueue();
      // Bloqueo mientras la página siguiente viene en camino.
      container.read(socialBlockEpochProvider.notifier).bump();
      final old = repository.gates.remove('fetchPosts')!;
      repository.posts = [post('p-bloqueado')];
      repository.postsNextCursor = null;
      old.complete();
      await loading;
      final feed = await container.read(wallFeedProvider.future);

      expect(feed.items.map((p) => p.id), ['p-bloqueado']);
      expect(feed.isLoadingMore, isFalse);
    });

    test('CM-67: un GET /me viejo no deshace el registro', () async {
      repository.profile = const SocialProfile(registered: false);
      final sub = container.listen(socialProfileProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(socialProfileProvider.future);

      // Vuelve a la app: sale otra lectura que todavía dice «sin registro».
      repository.gates['fetchMe'] = Completer<void>();
      clock.now = clock.now.add(const Duration(minutes: 2));
      container.read(socialProfileProvider.notifier).refreshIfStale();
      await pumpEventQueue();

      final applied = await container
          .read(socialProfileProvider.notifier)
          .register(name: 'Ana López', acceptRules: true);
      expect(applied, isTrue);
      repository.gates.remove('fetchMe')!.complete();
      await pumpEventQueue();

      final profile = await container.read(socialProfileProvider.future);
      expect(profile.registered, isTrue);
      expect(profile.name, 'Ana López');
    });

    test(
      'CM-68: un segundo toque mientras va el primero no hace nada',
      () async {
        repository.posts = [post('p1', reactions: 4)];
        final sub = container.listen(wallFeedProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(wallFeedProvider.future);
        final actions = container.read(socialActionsProvider);

        repository.gates['setReaction'] = Completer<void>();
        repository.reactionResult = (count: 5, mine: true);
        final first = actions.toggleReaction(
          container.read(wallFeedProvider).value!.items.single,
        );
        await pumpEventQueue();
        await actions.toggleReaction(
          container.read(wallFeedProvider).value!.items.single,
        );
        repository.gates['setReaction']!.complete();
        await first;

        expect(repository.count('setReaction'), 1);
        final current = container.read(wallFeedProvider).value!.items.single;
        expect(current.reactedByMe, isTrue);
        expect(current.reactionCount, 5);
      },
    );

    test('CM-68: «Acompañar» cambia en todas las listas abiertas', () async {
      final intention = SocialIntention(
        id: 'i1',
        kind: IntentionKind.intention,
        body: 'Por la paz',
        createdAt: kSocialNow,
        mine: true,
        author: member('account-1', 'Persona de Prueba'),
      );
      repository.intentions = [intention];
      const all = (kind: IntentionKind.intention, mine: false);
      const mine = (kind: null, mine: true);
      final a = container.listen(intentionsFeedProvider(all), (_, _) {});
      final b = container.listen(intentionsFeedProvider(mine), (_, _) {});
      addTearDown(a.close);
      addTearDown(b.close);
      await container.read(intentionsFeedProvider(all).future);
      await container.read(intentionsFeedProvider(mine).future);

      await container.read(socialActionsProvider).toggleAccompany(intention);

      for (final query in [all, mine]) {
        final item = container
            .read(intentionsFeedProvider(query))
            .value!
            .items
            .single;
        expect(item.accompaniedByMe, isTrue, reason: '$query');
        expect(item.accompanyCount, 1, reason: '$query');
      }
    });

    test('CM-70: comentar algo retirado no deja pendiente', () async {
      repository.posts = [post('p1')];
      final sub = container.listen(wallFeedProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(wallFeedProvider.future);
      final item = pending(
        'k1',
        kind: SocialPendingKind.comment,
        parentId: 'p1',
        owner: 'account-1',
      );
      container.read(socialPendingProvider.notifier).upsert(item);
      repository.errors['createComment'] = const ApiRejectedError(
        statusCode: 404,
        code: 'not_found',
      );

      final result = await container.read(socialActionsProvider).send(item);

      expect(result.status, SocialSendStatus.rejected);
      expect(result.error!.code, 'not_found');
      expect(container.read(socialPendingProvider), isEmpty);
      expect(container.read(wallFeedProvider).value!.items, isEmpty);
    });

    test('CM-75: abrir «Mis preguntas» apaga las respuestas sin ver', () async {
      repository.profile = const SocialProfile(
        registered: true,
        name: 'Ana López',
        answeredUnseen: 2,
      );
      final profile = container.listen(socialProfileProvider, (_, _) {});
      addTearDown(profile.close);
      expect(
        (await container.read(socialProfileProvider.future)).hasNews,
        isTrue,
      );

      final mine = container.listen(
        questionsFeedProvider(QuestionScope.mine),
        (_, _) {},
      );
      addTearDown(mine.close);
      await container.read(questionsFeedProvider(QuestionScope.mine).future);

      final now = container.read(socialProfileProvider).value!;
      expect(now.answeredUnseen, 0);
      expect(now.hasNews, isFalse);
      expect(repository.count('fetchMe'), 1);
    });
  });

  group('revisión 2 (CM-77 a CM-83)', () {
    test('CM-77: si el disco no confirma el borrado, clearAll avisa', () async {
      final c = ProviderContainer(
        overrides: await socialOverrides(
          repository: repository,
          clock: clock,
          sharedPreferences: _UnconfirmedRemovePrefs(),
        ),
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      await expectLater(
        c.read(socialGenerationProvider.notifier).clearAll(),
        throwsStateError,
      );
      // La generación ya subió: nada en camino vuelve a guardar.
      expect(c.read(socialGenerationProvider), 1);
    });

    test('CM-77: el borrado espera a la escritura que ya iba', () async {
      final storage = container.read(socialPendingStorageProvider);
      final order = <String>[];
      final write = Completer<void>();
      final saving = storage.run(() async {
        await write.future;
        order.add('guardar');
      });
      final clearing = container
          .read(socialGenerationProvider.notifier)
          .clearAll()
          .then((_) => order.add('borrar'));
      await pumpEventQueue();
      expect(order, isEmpty);
      write.complete();
      await saving;
      await clearing;
      expect(order, ['guardar', 'borrar']);
    });

    test(
      'CM-79: un comentario nuevo no queda antes de los que faltan',
      () async {
        SocialComment comment(String id) => SocialComment(
          id: id,
          author: member('u-$id', 'Juan Pérez'),
          body: 'Comentario $id',
          createdAt: kSocialNow,
        );
        final provider = postCommentsProvider('p1');
        repository.comments['p1'] = [comment('c1'), comment('c2')];
        repository.commentsNextCursor['p1'] = 'c2';
        final sub = container.listen(provider, (_, _) {});
        addTearDown(sub.close);
        await container.read(provider.future);

        await container
            .read(socialActionsProvider)
            .send(
              pending('k1', kind: SocialPendingKind.comment, parentId: 'p1'),
            );
        expect(container.read(provider).value!.items.map((c) => c.id), [
          'c1',
          'c2',
          'c-k1',
        ]);

        // La página siguiente trae comentarios anteriores y la copia del nuevo.
        repository.comments['p1'] = [comment('c3'), comment('c-k1')];
        repository.commentsNextCursor['p1'] = 'c-k1';
        await container.read(provider.notifier).loadMore();
        expect(container.read(provider).value!.items.map((c) => c.id), [
          'c1',
          'c2',
          'c3',
          'c-k1',
        ]);

        repository.comments['p1'] = [comment('c4')];
        repository.commentsNextCursor['p1'] = null;
        await container.read(provider.notifier).loadMore();
        expect(container.read(provider).value!.items.map((c) => c.id), [
          'c1',
          'c2',
          'c3',
          'c-k1',
          'c4',
        ]);
      },
    );

    test('CM-79: si el servidor aún no lo entrega, sigue al final', () async {
      SocialComment comment(String id) => SocialComment(
        id: id,
        author: member('u-$id', 'Juan Pérez'),
        body: 'Comentario $id',
        createdAt: kSocialNow,
      );
      final provider = postCommentsProvider('p1');
      repository.comments['p1'] = [comment('c1')];
      repository.commentsNextCursor['p1'] = 'c1';
      final sub = container.listen(provider, (_, _) {});
      addTearDown(sub.close);
      await container.read(provider.future);
      await container
          .read(socialActionsProvider)
          .send(pending('k1', kind: SocialPendingKind.comment, parentId: 'p1'));

      repository.comments['p1'] = [comment('c2')];
      await container.read(provider.notifier).loadMore();
      expect(container.read(provider).value!.items.map((c) => c.id), [
        'c1',
        'c2',
        'c-k1',
      ]);
    });

    test('CM-80: con el reloj atrasado ya no se reintenta', () async {
      final item = pending(
        'k1',
        at: clock.now.add(const Duration(hours: 1)),
        owner: 'account-1',
      );
      final result = await container.read(socialActionsProvider).send(item);
      expect(result.status, SocialSendStatus.expired);
      expect(repository.count('createPost'), 0);
    });

    test('CM-83: un GET /me viejo no vuelve a encender el punto', () async {
      repository.profile = const SocialProfile(
        registered: true,
        name: 'Ana López',
        answeredUnseen: 2,
      );
      final profile = container.listen(socialProfileProvider, (_, _) {});
      addTearDown(profile.close);
      await container.read(socialProfileProvider.future);

      // Sale una lectura que todavía dice «2 sin ver»...
      repository.gates['fetchMe'] = Completer<void>();
      clock.now = clock.now.add(const Duration(minutes: 2));
      container.read(socialProfileProvider.notifier).refreshIfStale();
      await pumpEventQueue();
      // ...y mientras tanto se abre «Mis preguntas».
      final mine = container.listen(
        questionsFeedProvider(QuestionScope.mine),
        (_, _) {},
      );
      addTearDown(mine.close);
      await container.read(questionsFeedProvider(QuestionScope.mine).future);
      repository.gates.remove('fetchMe')!.complete();

      final now = await container.read(socialProfileProvider.future);
      expect(now.answeredUnseen, 0);
      expect(now.hasNews, isFalse);
    });
  });
}

/// Teléfono que no confirma el borrado en disco, aunque ya no tenga la clave
/// en memoria (así se porta SharedPreferences 2.5.5).
class _UnconfirmedRemovePrefs extends Fake implements SharedPreferences {
  @override
  String? getString(String key) => null;

  @override
  bool containsKey(String key) => false;

  @override
  Future<bool> remove(String key) async => false;
}
