// CM-48: un cierre de sesión forzado o una recuperación de sesión descarta lo
// social que siga en camino.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/favorites/favorite_item.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:mocktail/mocktail.dart';

import '../../views/social/fake_social_repository.dart';

class _FakeHttpApiService extends Mock implements HttpApiService {
  final callbacks = <AuthStateCallback>[];

  @override
  void addAuthCallback(AuthStateCallback callback) => callbacks.add(callback);

  @override
  void removeAuthCallback(AuthStateCallback callback) =>
      callbacks.remove(callback);

  void fire(AuthEvent event) {
    for (final cb in List.of(callbacks)) {
      cb(event);
    }
  }
}

class _FakeAuthRepository extends Mock implements AuthRepository {
  @override
  void resetAuthState() {}
}

class _FakeFavoritesRepository extends Mock implements FavoritesRepository {
  @override
  bool get hasPendingSync => false;

  @override
  Future<List<FavoriteItem>> loadFavorites() async => [];

  @override
  Future<void> clearLocal() async {}
}

void main() {
  late FakeSocialRepository repository;
  late _FakeHttpApiService http;
  late ProviderContainer container;

  setUp(() async {
    repository = FakeSocialRepository();
    http = _FakeHttpApiService();
    container = ProviderContainer(
      overrides: [
        ...await socialOverrides(repository: repository),
        httpApiServiceProvider.overrideWithValue(http),
        authRepositorySyncProvider.overrideWithValue(_FakeAuthRepository()),
        favoritesRepositoryProvider.overrideWithValue(
          _FakeFavoritesRepository(),
        ),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.read(authStateListenerProvider);
  });

  for (final event in AuthEvent.values) {
    test('${event.name} sube la generación social', () async {
      final before = container.read(socialGenerationProvider);
      http.fire(event);
      await pumpEventQueue();
      expect(container.read(socialGenerationProvider), before + 1);
    });
  }

  test('un perfil pendiente durante el cierre forzado se descarta', () async {
    final sub = container.listen(socialProfileProvider, (_, _) {});
    addTearDown(sub.close);
    repository.gates['fetchMe'] = Completer<void>();
    repository.profile = const SocialProfile(
      registered: true,
      name: 'Cuenta Anterior',
    );
    await pumpEventQueue();

    http.fire(AuthEvent.forceLogout);
    // La cuenta siguiente todavía no se registra.
    final gate = repository.gates.remove('fetchMe')!;
    repository.profile = const SocialProfile(registered: false);
    gate.complete();

    final profile = await container.read(socialProfileProvider.future);
    expect(profile.registered, isFalse);
    expect(profile.name, isNull);
  });
}
