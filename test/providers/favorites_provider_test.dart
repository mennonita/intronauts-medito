import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

FavoriteItem _item(String id, int timestamp) => FavoriteItem(
  id: id,
  title: 'Title $id',
  type: FavoriteItemType.track,
  timestamp: timestamp,
);

/// In-memory stand-in for local prefs + the /favorites endpoint.
class _FakeRepository implements FavoritesRepository {
  _FakeRepository({required this.local, required this.server});

  List<FavoriteItem> local;
  List<FavoriteItem> server;
  Map<String, int> removed = {};
  Map<String, FavoriteItem> pendingAdded = {};
  bool failPosts = false;
  final posts = <List<String>>[];

  /// When set, GET waits on this and returns the server list as it was
  /// when the request started (a slow fetch racing a removal).
  Completer<void>? holdGet;
  Completer<void>? holdPost;
  Completer<void>? firstPost;

  @override
  bool hasPendingSync = false;
  @override
  Future<void> setPendingSync(bool pending) async => hasPendingSync = pending;

  @override
  Future<List<FavoriteItem>> loadFavorites() async => [...local];

  @override
  Future<void> saveFavorites(List<FavoriteItem> favorites) async =>
      local = [...favorites];

  @override
  Future<List<FavoriteItem>> loadFavoritesFromServer() async {
    final snapshot = [...server];
    if (holdGet != null) await holdGet!.future;
    return snapshot;
  }

  @override
  Future<void> syncWithServer(List<FavoriteItem> favorites) async {
    final waiting = holdPost;
    if (waiting != null) {
      holdPost = null;
      firstPost?.complete();
      await waiting.future;
    }
    if (failPosts) throw Exception('Contains invalid characters');
    posts.add(favorites.map((f) => f.id).toList());
    server = [...favorites];
  }

  @override
  Future<Map<String, int>> loadRemovedFavorites() async => {...removed};

  @override
  Future<void> saveRemovedFavorites(Map<String, int> value) async =>
      removed = {...value};

  @override
  Future<Map<String, FavoriteItem>> loadPendingAddedFavorites() async => {
    ...pendingAdded,
  };

  @override
  Future<void> savePendingAddedFavorites(
    Map<String, FavoriteItem> value,
  ) async => pendingAdded = {...value};

  @override
  Future<void> clearLocal() async {
    local = [];
    removed = {};
    pendingAdded = {};
    hasPendingSync = false;
  }
}

class _MockHttpApiService extends Mock implements HttpApiService {}

Future<ProviderContainer> _start(_FakeRepository repo) async {
  final container = ProviderContainer(
    overrides: [favoritesRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  await container.read(favoritesNotifierProvider.future);
  return container;
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

List<String> _ids(ProviderContainer c) =>
    c.read(favoritesNotifierProvider).value!.map((f) => f.id).toList();

void main() {
  test('coalesces edits while one favorites POST is in flight', () async {
    final repo = _FakeRepository(local: [], server: []);
    final container = await _start(repo);
    await _settle();
    final notifier = container.read(favoritesNotifierProvider.notifier);

    final held = Completer<void>();
    repo.holdPost = held;
    repo.firstPost = Completer<void>();
    final add = notifier.addToFavorites(_item('a', 1));
    await repo.firstPost!.future;
    final remove = notifier.removeFromFavorites('a');
    await _settle();

    expect(repo.posts, isEmpty);
    expect(repo.hasPendingSync, true);
    held.complete();
    await Future.wait([add, remove]);

    expect(repo.posts, [
      ['a'],
      <String>[],
    ]);
    expect(repo.server, isEmpty);
    expect(repo.hasPendingSync, false);
  });

  test(
    'removal during a slow fetch is not undone by the stale response',
    () async {
      final repo = _FakeRepository(
        local: [_item('a', 1), _item('b', 2)],
        server: [_item('a', 1), _item('b', 2)],
      )..holdGet = Completer<void>();
      final container = await _start(repo);

      await container
          .read(favoritesNotifierProvider.notifier)
          .removeFromFavorites('a');
      repo.holdGet!.complete();
      await _settle();

      expect(_ids(container), ['b']);
      expect(repo.local.map((f) => f.id), ['b']);
      expect(repo.server.map((f) => f.id), ['b']);
    },
  );

  test(
    'removal whose upload failed stays removed and is re-pushed later',
    () async {
      final repo = _FakeRepository(
        local: [_item('a', 1), _item('b', 2)],
        server: [_item('a', 1), _item('b', 2)],
      );
      var container = await _start(repo);
      await _settle();

      repo.failPosts = true;
      await container
          .read(favoritesNotifierProvider.notifier)
          .removeFromFavorites('a');
      expect(repo.server.map((f) => f.id), containsAll(['a', 'b']));
      expect(repo.hasPendingSync, true);

      // Next launch, uploads working again.
      container.dispose();
      repo.failPosts = false;
      container = await _start(repo);
      await _settle();

      expect(_ids(container), ['b']);
      expect(repo.server.map((f) => f.id), ['b']);
    },
  );

  test('removing the last favourite clears it on the server', () async {
    final repo = _FakeRepository(
      local: [_item('a', 1)],
      server: [_item('a', 1)],
    );
    var container = await _start(repo);
    await _settle();

    await container
        .read(favoritesNotifierProvider.notifier)
        .removeFromFavorites('a');
    expect(repo.posts.last, isEmpty);

    container.dispose();
    container = await _start(repo);
    await _settle();
    expect(_ids(container), isEmpty);
  });

  test(
    'confirmed removals are forgotten; re-adding clears the removal',
    () async {
      final repo = _FakeRepository(
        local: [_item('a', 1), _item('b', 2)],
        server: [_item('a', 1), _item('b', 2)],
      );
      final container = await _start(repo);
      await _settle();
      final notifier = container.read(favoritesNotifierProvider.notifier);

      await notifier.removeFromFavorites('a');
      expect(repo.removed.keys, ['a']);

      await notifier.addToFavorites(_item('a', 3));
      expect(repo.removed, isEmpty);

      await notifier.removeFromFavorites('b');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await notifier.refreshFromServer();
      expect(repo.removed, isEmpty, reason: 'server no longer has b');
    },
  );

  test('never pushes an empty list when nothing was removed', () async {
    final repo = _FakeRepository(local: [], server: []);
    final container = await _start(repo);
    await _settle();

    await container.read(favoritesNotifierProvider.notifier).syncWithServer();
    expect(repo.posts, isEmpty);
  });

  group('clearLocal (sign-out / account switch)', () {
    test('drops the local copy without touching the server', () async {
      final repo = _FakeRepository(
        local: [_item('a', 1)],
        server: [_item('a', 1)],
      );
      final container = await _start(repo);
      await _settle();
      repo.removed = {'x': 5};

      await container.read(favoritesNotifierProvider.notifier).clearLocal();

      expect(_ids(container), isEmpty);
      expect(repo.local, isEmpty);
      expect(repo.removed, isEmpty);
      expect(repo.posts, isEmpty, reason: 'must not wipe the server copy');
      expect(repo.server.map((f) => f.id), ['a']);
    });

    test('a fetch still in flight cannot bring the old list back', () async {
      final repo = _FakeRepository(
        local: [_item('a', 1)],
        server: [_item('a', 1), _item('b', 2)],
      )..holdGet = Completer<void>();
      final container = await _start(repo);

      await container.read(favoritesNotifierProvider.notifier).clearLocal();
      repo.holdGet!.complete();
      await _settle();
      await _settle();

      expect(_ids(container), isEmpty);
      expect(repo.local, isEmpty);
      expect(repo.posts, isEmpty);
    });

    test(
      'rebuilding after sign-in loads the new account from the server',
      () async {
        // Signed in as the old account: its favourites are local and synced.
        final repo = _FakeRepository(
          local: [_item('old-account', 1)],
          server: [_item('old-account', 1)],
        );
        final container = await _start(repo);
        await _settle();

        // Sign out, then sign in as a different account.
        await container.read(favoritesNotifierProvider.notifier).clearLocal();
        repo.server = [_item('new-account', 2)];
        repo.posts.clear();
        container.invalidate(favoritesNotifierProvider);
        await container.read(favoritesNotifierProvider.future);
        await _settle();
        await _settle();

        expect(_ids(container), ['new-account']);
        expect(repo.server.map((f) => f.id), ['new-account']);
        expect(
          repo.posts.expand((p) => p),
          isNot(contains('old-account')),
          reason: 'the old account must never be uploaded to the new one',
        );
      },
    );
  });

  group('409 state_version_conflict delta reconciliation (FAV-01)', () {
    Map<String, dynamic> dto(String id, int timestamp) => {
      'id': id,
      'type': 'track',
      'timestamp': timestamp,
      'title': 'Title $id',
      'subtitle': '',
      'path': '/tracks/$id',
    };

    test(
      'reapplies unsynced local add and remove on top of concurrent remote updates and pushes with new stateVersion',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var serverVersion = 2;
        var serverItems = <Map<String, dynamic>>[dto('a', 100)];
        final postedBodies = <Map<String, dynamic>>[];

        when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
          _,
        ) async {
          return {'stateVersion': serverVersion, 'results': serverItems};
        });

        var failNextPost = false;
        when(
          () => mockHttp.postRequest(
            HTTPConstants.favorites,
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          if (failNextPost) {
            throw const NetworkConnectionError();
          }
          final rawBody = invocation.namedArguments[#body];
          final body = rawBody is Map<String, dynamic>
              ? rawBody
              : <String, dynamic>{'items': rawBody};
          postedBodies.add(body);
          final expectedVersion = body['stateVersion'] as int?;
          if (expectedVersion != serverVersion) {
            throw const ApiRejectedError(
              statusCode: 409,
              code: 'state_version_conflict',
            );
          }
          serverVersion++;
          final items = (body['items'] as List).cast<Map<String, dynamic>>();
          serverItems = [
            for (final item in items)
              dto(item['id'] as String, item['timestamp'] as int),
          ];
          return {'stateVersion': serverVersion};
        });

        late ProviderContainer container;
        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
          onStateVersionConflict: (reconciled) {
            container
                .read(favoritesNotifierProvider.notifier)
                .applyReconciledFavorites(reconciled);
          },
        );
        container = ProviderContainer(
          overrides: [favoritesRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        await container.read(favoritesNotifierProvider.future);
        await _settle();
        await _settle();
        expect(_ids(container), ['a']);
        expect(repo.stateVersion, 2);

        // Device 1 goes offline, removes 'a' and adds 'local-x'.
        failNextPost = true;
        final notifier = container.read(favoritesNotifierProvider.notifier);
        await notifier.removeFromFavorites('a');
        await notifier.addToFavorites(_item('local-x', 300));
        expect(repo.hasPendingSync, isTrue);
        expect((await repo.loadPendingAddedFavorites()).keys, ['local-x']);
        expect((await repo.loadRemovedFavorites()).keys, ['a']);

        // Meanwhile Device 2 concurrently adds 'remote-y', advancing version 2 -> 3.
        serverVersion = 3;
        serverItems = [dto('a', 100), dto('remote-y', 250)];

        // Device 1 reconnects and syncs with stale stateVersion=2.
        failNextPost = false;
        await notifier.syncWithServer(allowEmpty: true);

        // First POST failed with 409 (version 2); retry POST sent merged ['local-x', 'remote-y'] with version 3.
        expect(postedBodies, hasLength(2));
        expect(postedBodies.first['stateVersion'], 2);
        expect(postedBodies.last['stateVersion'], 3);
        expect(
          (postedBodies.last['items'] as List)
              .map((item) => (item as Map)['id'])
              .toList(),
          ['local-x', 'remote-y'],
        );

        expect(repo.stateVersion, 4);
        expect(repo.hasPendingSync, isFalse);
        expect(await repo.loadPendingAddedFavorites(), isEmpty);
        expect(await repo.loadRemovedFavorites(), isEmpty);
        expect(_ids(container), ['local-x', 'remote-y']);
        expect((await repo.loadFavorites()).map((f) => f.id).toList(), [
          'local-x',
          'remote-y',
        ]);
      },
    );

    test(
      'keeps pending sync and local deltas when retry after 409 fails',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var getCalls = 0;
        when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
          _,
        ) async {
          getCalls++;
          return {
            'stateVersion': getCalls == 1 ? 2 : 3,
            'results': [
              dto('a', 100),
              if (getCalls > 1) dto('remote-y', 250),
            ],
          };
        });

        var postCalls = 0;
        when(
          () => mockHttp.postRequest(
            HTTPConstants.favorites,
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async {
          postCalls++;
          if (postCalls == 1) {
            throw const ApiRejectedError(
              statusCode: 409,
              code: 'state_version_conflict',
            );
          }
          throw const NetworkConnectionError();
        });

        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
        );
        await repo.loadFavoritesFromServer();
        await repo.savePendingAddedFavorites({'local-x': _item('local-x', 300)});
        await repo.setPendingSync(true);

        await expectLater(
          repo.syncWithServer([_item('a', 100), _item('local-x', 300)]),
          throwsA(isA<NetworkConnectionError>()),
        );

        // Merged list is preserved locally, and pending sync/deltas stay intact for retry.
        expect(repo.hasPendingSync, isTrue);
        expect((await repo.loadPendingAddedFavorites()).keys, ['local-x']);
        expect((await repo.loadFavorites()).map((f) => f.id).toList(), [
          'local-x',
          'remote-y',
          'a',
        ]);
      },
    );

    test(
      'scopes favorites, pending queue, and stateVersion by userId so account recovery never leaks or overwrites account B',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.userId: 'anon-a',
          SharedPreferenceConstants.serverUserId: 'anon-a',
        });
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var activeUser = 'anon-a';
        final postedForB = <Object?>[];

        when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
          _,
        ) async {
          if (activeUser == 'anon-a') {
            return {'stateVersion': 5, 'results': [dto('shared-a', 100)]};
          }
          return {'stateVersion': 12, 'results': [dto('fav-b-server', 200)]};
        });

        when(
          () => mockHttp.postRequest(
            HTTPConstants.favorites,
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          if (activeUser == 'anon-a') {
            throw const NetworkConnectionError();
          }
          postedForB.add(invocation.namedArguments[#body]);
          return {'stateVersion': 13};
        });

        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
          activeUserIdProvider: () => activeUser,
        );
        final container = ProviderContainer(
          overrides: [favoritesRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        // Account A loads server list, then goes offline and creates unsynced changes.
        await container.read(favoritesNotifierProvider.future);
        await _settle();
        await _settle();
        final notifier = container.read(favoritesNotifierProvider.notifier);
        await notifier.addToFavorites(_item('pending-from-a', 300));
        await notifier.removeFromFavorites('shared-a');

        expect(repo.hasPendingSync, isTrue);
        expect((await repo.loadPendingAddedFavorites()).keys, [
          'pending-from-a',
        ]);
        expect((await repo.loadRemovedFavorites()).keys, ['shared-a']);
        expect(repo.stateVersion, 5);

        // Simulate email recovery: pause queue, seal legacy keys, switch to Account B, rebuild.
        notifier.pauseForSessionRecovery();
        await FavoritesRepositoryImpl.sealLegacyFavoritesForAccountSwitch(
          prefs,
          previousUserId: 'anon-a',
        );
        activeUser = 'recovered-b';
        await prefs.setString(
          SharedPreferenceConstants.serverUserId,
          'recovered-b',
        );

        container.invalidate(favoritesNotifierProvider);
        await container.read(favoritesNotifierProvider.future);
        await _settle();
        await _settle();

        // Account B must NEVER replay Account A's pending changes or inherit its stateVersion.
        expect(postedForB, isEmpty);
        expect(_ids(container), ['fav-b-server']);
        expect(repo.hasPendingSync, isFalse);
        expect(await repo.loadPendingAddedFavorites(), isEmpty);
        expect(await repo.loadRemovedFavorites(), isEmpty);
        expect(repo.stateVersion, 12);
      },
    );

    test(
      'legacy unscoped anonymous keys fall back read-only ONLY for the initial anonymous account and never for a second userId',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.userId: 'anon-initial',
          SharedPreferenceConstants.favorites:
              '[{"id":"legacy-fav","title":"Legacy","type":"track","timestamp":10}]',
          SharedPreferenceConstants.favoritesPendingSync: true,
          FavoritesRepositoryImpl.stateVersionKey: 7,
        });
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var activeUser = 'anon-initial';
        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
          activeUserIdProvider: () => activeUser,
        );

        // Initial anonymous account reads legacy unscoped keys safely.
        expect((await repo.loadFavorites()).map((f) => f.id).toList(), [
          'legacy-fav',
        ]);
        expect(repo.hasPendingSync, isTrue);
        expect(repo.stateVersion, 7);

        // A second distinct userId MUST NOT read those legacy unscoped keys.
        activeUser = 'recovered-user-b';
        expect(await repo.loadFavorites(), isEmpty);
        expect(repo.hasPendingSync, isFalse);
        expect(repo.stateVersion, isNull);
      },
    );

    test(
      'FAV-01: migrates legacy unscoped favorites when client_id and serverUserId differ for the same initial account, and blocks after sealLegacyFavoritesForAccountSwitch',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.userId: 'client-anon-111',
          SharedPreferenceConstants.serverUserId: 'server-anon-999',
          SharedPreferenceConstants.favorites:
              '[{"id":"legacy-migrated","title":"Legacy","type":"track","timestamp":42}]',
          SharedPreferenceConstants.favoritesPendingSync: true,
          FavoritesRepositoryImpl.stateVersionKey: 4,
        });
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var activeUser = 'server-anon-999';
        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
          activeUserIdProvider: () => activeUser,
        );

        // Same first anonymous account operating under me.id (serverUserId != client_id)
        // MUST be able to read and migrate its legacy unscoped favorites.
        expect((await repo.loadFavorites()).map((f) => f.id).toList(), [
          'legacy-migrated',
        ]);
        expect(repo.hasPendingSync, isTrue);
        expect(repo.stateVersion, 4);

        // Even if client_id wrote/claimed before /me resolved, serverUserId still works pre-seal.
        await prefs.setString(
          FavoritesRepositoryImpl.legacyOwnerKey,
          'client-anon-111',
        );
        expect((await repo.loadFavorites()).map((f) => f.id).toList(), [
          'legacy-migrated',
        ]);

        // Once sealed for an account switch, a recovered second account MUST NOT read legacy keys.
        await FavoritesRepositoryImpl.sealLegacyFavoritesForAccountSwitch(
          prefs,
          previousUserId: 'server-anon-999',
        );
        await prefs.setString(
          SharedPreferenceConstants.serverUserId,
          'recovered-account-b',
        );
        activeUser = 'recovered-account-b';

        expect(await repo.loadFavorites(), isEmpty);
        expect(repo.hasPendingSync, isFalse);
        expect(repo.stateVersion, isNull);
      },
    );

    test(
      'FAV-01: aborts 409 conflict retry immediately when http.authEpoch rotates mid-conflict before /me resolves',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.userId: 'account-a',
          SharedPreferenceConstants.serverUserId: 'account-a',
        });
        final prefs = await SharedPreferences.getInstance();
        final mockHttp = _MockHttpApiService();

        var httpEpoch = 1;
        when(() => mockHttp.authEpoch).thenAnswer((_) => httpEpoch);

        final firstPostStarted = Completer<void>();
        final releaseFirstPost409 = Completer<void>();
        final postEpochs = <int>[];
        var getCalls = 0;

        when(() => mockHttp.getRequest(HTTPConstants.favorites)).thenAnswer((
          _,
        ) async {
          getCalls++;
          return {'stateVersion': 2, 'results': [dto('fav-a', 100)]};
        });
        when(
          () => mockHttp.postRequest(
            HTTPConstants.favorites,
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async {
          postEpochs.add(httpEpoch);
          if (postEpochs.length == 1) {
            if (!firstPostStarted.isCompleted) firstPostStarted.complete();
            await releaseFirstPost409.future;
            throw const ApiRejectedError(
              statusCode: 409,
              code: 'state_version_conflict',
            );
          }
          return {'stateVersion': 3};
        });

        // activeUserId intentionally stays 'account-a' to simulate /me still pending!
        final repo = FavoritesRepositoryImpl(
          httpApiService: mockHttp,
          prefs: prefs,
          activeUserIdProvider: () => 'account-a',
        );
        await repo.loadFavoritesFromServer();
        await repo.savePendingAddedFavorites({
          'local-a': _item('local-a', 200),
        });
        await repo.setPendingSync(true);

        final syncFuture = repo.syncWithServer([
          _item('fav-a', 100),
          _item('local-a', 200),
        ]);
        await firstPostStarted.future;

        // Session rotates to Account B credentials BEFORE /me updates activeUserId.
        httpEpoch = 2;
        releaseFirstPost409.complete();
        await syncFuture;

        // Must NEVER retry GET or POST under epoch 2 (Account B credentials)!
        expect(postEpochs, [1]);
        expect(getCalls, 1);
      },
    );
  });
}
