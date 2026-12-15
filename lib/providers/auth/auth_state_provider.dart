import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/utils/logger.dart';

// Auth events that can be emitted
enum AuthStateEvent { forceLogout }

// Stream controller for auth state events
final _authStateController = StreamController<AuthStateEvent>.broadcast();

// Provider that exposes the auth state stream
final authStateStreamProvider = StreamProvider<AuthStateEvent>((ref) {
  return _authStateController.stream;
});

// Provider that listens to HTTP service auth events and propagates them
final authStateListenerProvider = Provider<void>((ref) {
  final authRepository = ref.watch(authRepositorySyncProvider);

  // Subscribe to auth events from the HTTP service. Read via the provider
  // (which defaults to `HttpApiService()`) so tests can override.
  final httpService = ref.read(httpApiServiceProvider);

  // IMPORTANT: store the registered closure in a named variable so we can
  // pass the EXACT same reference to removeAuthCallback on dispose. Dart
  // closures are compared by identity in `List.remove`, and a previous
  // version of this code passed a fresh `(event) {}` to removeAuthCallback
  // — a different object that would never match, so callbacks leaked on
  // every provider invalidation (every ref.watch rebuild added one more,
  // and a single forceLogout fired all of them). See audit P0-3.
  void onAuthEvent(AuthEvent event) {
    authRepository.resetAuthState();
    // Lo social de la sesión anterior se descarta (CM-48).
    ref.read(socialGenerationProvider.notifier).bump();
    if (event == AuthEvent.recoverSession) {
      // La cuenta se recupera con el mismo identificador del dispositivo.
      ref.read(favoritesNotifierProvider.notifier).pauseForSessionRecovery();
      unawaited(_pauseDreamYogaForSessionRecovery(ref));
    } else {
      unawaited(_clearLocalFavorites(ref));
      unawaited(_clearLocalDreamYoga(ref));
    }
    _authStateController.add(AuthStateEvent.forceLogout);
  }

  httpService.addAuthCallback(onAuthEvent);
  ref.onDispose(() => httpService.removeAuthCallback(onAuthEvent));
});

Future<void> _clearLocalFavorites(Ref ref) async {
  try {
    await ref.read(favoritesNotifierProvider.notifier).clearLocal();
  } catch (e) {
    AppLogger.e('AUTH_STATE', 'Failed to clear favourites on logout: $e');
  }
}

Future<void> _pauseDreamYogaForSessionRecovery(Ref ref) async {
  try {
    await ref.read(dreamYogaLifecycleProvider).pauseForSessionRecovery();
  } catch (e) {
    AppLogger.e(
      'AUTH_STATE',
      'Failed to pause Dream Yoga during session recovery: $e',
    );
  }
}

Future<void> _clearLocalDreamYoga(Ref ref) async {
  try {
    await ref
        .read(dreamYogaLifecycleProvider)
        .clearForSignOutOrDeletion(wipeAllAudio: true);
  } catch (e) {
    AppLogger.e('AUTH_STATE', 'Failed to clear Dream Yoga on logout: $e');
  }
}

// Helper to dispose the controller (call in app shutdown)
void disposeAuthStateController() {
  _authStateController.close();
}
