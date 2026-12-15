import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/repositories/dream_yoga/dream_yoga_repository.dart';
import 'package:medito/services/dream_yoga/dream_voice_capture_service.dart';
import 'package:medito/services/dream_yoga/dream_yoga_launch_gate.dart';
import 'package:medito/services/dream_yoga/dream_yoga_native_channels.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clave de marca para Yoga de los Sueños (inyectable en pruebas).
final dreamYogaBrandKeyProvider = Provider<String>((ref) => brandFileSlug());

/// Reloj inyectable para pruebas deterministas de Yoga de los Sueños.
final dreamYogaClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

/// Canales y adaptadores nativos inyectables para pruebas sin hardware.
final dreamYogaStorageChannelProvider = Provider<DreamYogaStorageChannel>(
  (_) => MethodChannelDreamYogaStorage(),
);

final dreamYogaVoiceChannelProvider = Provider<DreamYogaVoiceChannel>((ref) {
  final channel = MethodChannelDreamYogaVoice();
  ref.onDispose(channel.dispose);
  return channel;
});

final dreamYogaAudioRecorderProvider = Provider<DreamAudioRecorder>((ref) {
  final recorder = RecordPluginDreamAudioRecorder();
  ref.onDispose(() => unawaited(recorder.dispose()));
  return recorder;
});

final dreamYogaNotificationsAdapterProvider =
    Provider<DreamYogaNotificationsAdapter>(
      (_) => const SharedPluginDreamYogaNotificationsAdapter(),
    );

SharedPreferences? _tryReadPrefs(Ref ref) {
  try {
    return ref.read(sharedPreferencesProvider);
  } catch (_) {
    return null;
  }
}

final dreamYogaRepositoryProvider = Provider<DreamYogaRepository>((ref) {
  return DreamYogaRepositoryImpl(
    client: ref.watch(httpApiServiceProvider),
    prefs: _tryReadPrefs(ref),
    brandKey: ref.watch(dreamYogaBrandKeyProvider),
  );
});

final dreamVoiceCaptureServiceProvider = Provider<DreamVoiceCaptureService>((
  ref,
) {
  final service = DreamVoiceCaptureService(
    storageChannel: ref.watch(dreamYogaStorageChannelProvider),
    voiceChannel: ref.watch(dreamYogaVoiceChannelProvider),
    recorder: ref.watch(dreamYogaAudioRecorderProvider),
    now: ref.watch(dreamYogaClockProvider),
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final dreamYogaNotificationsServiceProvider =
    Provider<DreamYogaNotificationsService>((ref) {
      return DreamYogaNotificationsService(
        adapter: ref.watch(dreamYogaNotificationsAdapterProvider),
        now: ref.watch(dreamYogaClockProvider),
        prefs: _tryReadPrefs(ref),
      );
    });

/// Guardia de sesión anclada a `HttpApiService.currentAuthEpoch` (`DY-20`, `DY-21`).
///
/// En cuanto `authEpoch` avanza (p. ej. al rotar credenciales en recuperación por
/// correo o limpieza de sesión), suspende síncronamente todas las escrituras,
/// reconciliaciones de audio y toques de notificaciones de Yoga de los Sueños
/// hasta que `/me` confirme la cuenta vigente para ese mismo `authEpoch`.
class DreamYogaSessionGuard {
  DreamYogaSessionGuard({
    required int Function() readAuthEpoch,
    SharedPreferences? prefs,
    String initialAccountId = '',
  }) : _readAuthEpoch = readAuthEpoch,
       _prefs = prefs,
       _confirmedEpoch = readAuthEpoch(),
       _confirmedAccountId = initialAccountId.trim(),
       _lastConfirmedAccountId =
           prefs
               ?.getString(SharedPreferenceConstants.dreamYogaLastAccountId)
               ?.trim() ??
           (initialAccountId.trim().isNotEmpty
               ? initialAccountId.trim()
               : null),
       _pendingSessionRecovery =
           prefs?.getBool(
             SharedPreferenceConstants.dreamYogaPendingSessionRecovery,
           ) ==
           true;

  final int Function() _readAuthEpoch;
  final SharedPreferences? _prefs;

  int? _suspendedEpoch;
  int _confirmedEpoch;
  int _sessionGeneration = 0;
  String _confirmedAccountId;
  String? _lastConfirmedAccountId;
  bool _pendingSessionRecovery;
  Completer<void>? _readyCompleter;

  int get currentAuthEpoch => _readAuthEpoch();
  int get sessionGeneration => _sessionGeneration;
  bool get pendingSessionRecovery => _pendingSessionRecovery;
  String? get lastConfirmedAccountId => _lastConfirmedAccountId;

  bool get isAwaitingMeConfirmation {
    final suspended = _suspendedEpoch;
    if (suspended == null) return false;
    return _confirmedEpoch < suspended || _confirmedEpoch < currentAuthEpoch;
  }

  /// Devuelve el identificador de cuenta SOLO cuando no hay una rotación de
  /// `authEpoch` pendiente de confirmación por `/me`.
  String get confirmedAccountId =>
      isAwaitingMeConfirmation ? '' : _confirmedAccountId;

  void onAuthEpochChanged(int newEpoch) {
    _suspendedEpoch = newEpoch;
    _sessionGeneration++;
    if (_readyCompleter == null || _readyCompleter!.isCompleted) {
      _readyCompleter = Completer<void>();
    }
  }

  void markPendingSessionRecovery() {
    _pendingSessionRecovery = true;
    _sessionGeneration++;
    unawaited(
      _prefs?.setBool(
        SharedPreferenceConstants.dreamYogaPendingSessionRecovery,
        true,
      ),
    );
  }

  void clearPendingSessionRecovery() {
    _pendingSessionRecovery = false;
    unawaited(
      _prefs?.remove(SharedPreferenceConstants.dreamYogaPendingSessionRecovery),
    );
  }

  /// Confirma la cuenta resuelta por `/me` para [authEpoch]. Ignora respuestas
  /// rezagadas cuyo [authEpoch] ya quedó atrás.
  bool confirmAccount({required String accountId, required int authEpoch}) {
    final liveEpoch = currentAuthEpoch;
    if (authEpoch < liveEpoch) {
      return false;
    }
    final trimmed = accountId.trim();
    final switched =
        _confirmedAccountId.isNotEmpty &&
        trimmed.isNotEmpty &&
        _confirmedAccountId != trimmed;
    if (switched) {
      _sessionGeneration++;
    }
    _confirmedEpoch = authEpoch;
    _confirmedAccountId = trimmed;
    if (trimmed.isNotEmpty) {
      _lastConfirmedAccountId = trimmed;
      unawaited(
        _prefs?.setString(
          SharedPreferenceConstants.dreamYogaLastAccountId,
          trimmed,
        ),
      );
    }
    if (_suspendedEpoch != null && authEpoch >= _suspendedEpoch!) {
      _suspendedEpoch = null;
      final completer = _readyCompleter;
      _readyCompleter = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }
    return true;
  }

  Future<void> waitForSessionReady({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (!isAwaitingMeConfirmation) return;
    final completer = _readyCompleter;
    if (completer == null || completer.isCompleted) return;
    try {
      await completer.future.timeout(timeout);
    } on TimeoutException {
      AppLogger.w(
        'DREAM_YOGA',
        'Timed out waiting for /me confirmation on authEpoch $currentAuthEpoch',
      );
    }
  }

  DreamYogaAudioSession currentAudioSession({required String brand}) {
    return DreamYogaAudioSession(
      accountId: confirmedAccountId,
      brand: brand,
      authEpoch: currentAuthEpoch,
      sessionGeneration: _sessionGeneration,
      isAwaitingMeConfirmation: isAwaitingMeConfirmation,
    );
  }

  void resetForLogout() {
    _confirmedAccountId = '';
    _lastConfirmedAccountId = null;
    _pendingSessionRecovery = false;
    _suspendedEpoch = null;
    _confirmedEpoch = currentAuthEpoch;
    _sessionGeneration++;
    final completer = _readyCompleter;
    _readyCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    unawaited(
      _prefs?.remove(SharedPreferenceConstants.dreamYogaLastAccountId),
    );
    unawaited(
      _prefs?.remove(SharedPreferenceConstants.dreamYogaPendingSessionRecovery),
    );
  }
}

final dreamYogaSessionGuardProvider = Provider<DreamYogaSessionGuard>((ref) {
  final http = ref.watch(httpApiServiceProvider);
  final prefs = _tryReadPrefs(ref);
  final initialMeId = () {
    try {
      return ref.read(meProvider).value?.id.trim() ?? '';
    } catch (_) {
      return '';
    }
  }();

  int readEpoch() {
    try {
      return http.currentAuthEpoch;
    } catch (_) {
      try {
        return http.authEpoch;
      } catch (_) {
        return 0;
      }
    }
  }

  final guard = DreamYogaSessionGuard(
    readAuthEpoch: readEpoch,
    prefs: prefs,
    initialAccountId: initialMeId,
  );

  void onEpoch(int epoch) => guard.onAuthEpochChanged(epoch);
  try {
    http.addAuthEpochListener(onEpoch);
    ref.onDispose(() {
      try {
        http.removeAuthEpochListener(onEpoch);
      } catch (_) {}
    });
  } catch (_) {}

  int meStartedEpoch = readEpoch();
  ref.listen(meProvider, (prev, next) {
    if (next.isLoading) {
      if (prev == null || !prev.isLoading) {
        meStartedEpoch = readEpoch();
      }
      return;
    }
    if (next.hasError) return;
    final resolved = next.value;
    final id = resolved?.id.trim() ?? '';
    final boundEpoch =
        (resolved != null ? readMeModelAuthEpoch(resolved) : null) ??
        meStartedEpoch;
    // DY-05: captura la cuenta anterior ANTES de confirmar la nueva para que la
    // limpieza post-recuperación cancele avisos incluso sin archivos de audio.
    final previousAccountId = guard.lastConfirmedAccountId;
    final confirmed = guard.confirmAccount(
      accountId: id,
      authEpoch: boundEpoch,
    );
    if (confirmed && id.isNotEmpty) {
      unawaited(
        ref
            .read(dreamYogaLifecycleProvider)
            .onSessionConfirmed(
              currentAccountId: id,
              authEpoch: boundEpoch,
              previousAccountIdOverride: previousAccountId,
            ),
      );
    }
  });

  return guard;
});

/// Coordinador del ciclo de vida de cuenta, recuperación OTP, audio local y avisos.
class DreamYogaLifecycleCoordinator {
  DreamYogaLifecycleCoordinator(this._ref);

  final Ref _ref;

  String get _brand => _ref.read(dreamYogaBrandKeyProvider);

  Future<bool> hasLocalAudioForAccount({required String accountId}) {
    final trimmed = accountId.trim();
    if (trimmed.isEmpty) return Future<bool>.value(false);
    return _ref
        .read(dreamVoiceCaptureServiceProvider)
        .hasLocalAudioForAccount(trimmed);
  }

  Future<void> prepareEmailRecovery({required String sourceAccountId}) async {
    final trimmed = sourceAccountId.trim();
    if (trimmed.isEmpty) return;
    await _ref
        .read(dreamVoiceCaptureServiceProvider)
        .prepareAccountRecoveryMigration(accountId: trimmed, brand: _brand);
  }

  Future<void> cancelEmailRecoveryForSameAccount({
    required String sourceAccountId,
  }) async {
    final trimmed = sourceAccountId.trim();
    if (trimmed.isEmpty) return;
    await _ref
        .read(dreamVoiceCaptureServiceProvider)
        .cancelPendingMigrationForSameAccount(accountId: trimmed, brand: _brand);
  }

  /// Llamado en `AuthEvent.recoverSession`: pausa grabación/dictado y marca
  /// recuperación preservando audio local y `pending_migrations/` (`DY-05B`, `DY-21`).
  Future<void> pauseForSessionRecovery() async {
    _ref.read(dreamYogaSessionGuardProvider).markPendingSessionRecovery();
    try {
      final voice = _ref.read(dreamVoiceCaptureServiceProvider);
      await voice.stopOnDeviceDictation();
      await voice.stopAndFlushActiveRecording();
    } catch (e) {
      AppLogger.w(
        'DREAM_YOGA',
        'Error stopping recording during session recovery: $e',
      );
    }
  }

  /// Llamado cuando `/me` confirma la cuenta vigente para el `authEpoch` en que
  /// inició la petición de `/me`.
  Future<DreamPostAuthAudioReport> onSessionConfirmed({
    required String currentAccountId,
    required int authEpoch,
    String? previousAccountIdOverride,
  }) async {
    final guard = _ref.read(dreamYogaSessionGuardProvider);
    final previousAccountId =
        previousAccountIdOverride ?? guard.lastConfirmedAccountId;
    final cameFromRecovery = guard.pendingSessionRecovery;
    final confirmed = guard.confirmAccount(
      accountId: currentAccountId,
      authEpoch: authEpoch,
    );
    if (!confirmed) {
      return const DreamPostAuthAudioReport(aborted: true);
    }

    final voice = _ref.read(dreamVoiceCaptureServiceProvider);
    final repository = _ref.read(dreamYogaRepositoryProvider);
    final notifications = _ref.read(dreamYogaNotificationsServiceProvider);

    final report = await voice.reconcilePostAuthAudio(
      readSession: () => guard.currentAudioSession(brand: _brand),
      verifyEntryIds: repository.verifyEntryIds,
      cameFromSessionRecovery: cameFromRecovery,
      lastConfirmedAccountId: previousAccountId,
      cancelDreamYogaNotifications: notifications.cancelAll,
    );

    if (!report.aborted && !report.suspended && cameFromRecovery) {
      guard.clearPendingSessionRecovery();
    }
    return report;
  }

  Future<DreamAudioReconcileReport> reconcileOrphanedAudio() async {
    final guard = _ref.read(dreamYogaSessionGuardProvider);
    final voice = _ref.read(dreamVoiceCaptureServiceProvider);
    final repository = _ref.read(dreamYogaRepositoryProvider);
    return voice.reconcileOrphanedAudio(
      readSession: () => guard.currentAudioSession(brand: _brand),
      verifyEntryIds: repository.verifyEntryIds,
    );
  }

  /// Limpieza completa en cierre de sesión explícito, borrado de cuenta o
  /// cierre forzado sin recuperación.
  Future<void> clearForSignOutOrDeletion({
    String? accountId,
    bool wipeAllAudio = true,
  }) async {
    final guard = _ref.read(dreamYogaSessionGuardProvider);
    guard.resetForLogout();
    try {
      final voice = _ref.read(dreamVoiceCaptureServiceProvider);
      if (wipeAllAudio || accountId == null || accountId.trim().isEmpty) {
        await voice.wipeAll();
      } else {
        await voice.wipeForAccount(accountId.trim(), brand: _brand);
      }
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Could not wipe local audio on logout: $e');
    }
    try {
      await _ref.read(dreamYogaNotificationsServiceProvider).cancelAll();
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Could not cancel notifications on logout: $e');
    }
    try {
      await _ref.read(dreamYogaRepositoryProvider).clearCache();
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Could not clear Dream Yoga cache: $e');
    }
  }
}

final dreamYogaLifecycleProvider = Provider<DreamYogaLifecycleCoordinator>(
  DreamYogaLifecycleCoordinator.new,
);

/// Compuerta en vivo para toques de notificación (`DY-09`, `DY-17`, `DY-20`).
final dreamYogaLaunchGateProvider = Provider<DreamYogaLaunchGate>((ref) {
  final guard = ref.watch(dreamYogaSessionGuardProvider);
  final repository = ref.watch(dreamYogaRepositoryProvider);
  final communityRepo = ref.watch(communityRepositoryProvider);
  final notifications = ref.watch(dreamYogaNotificationsServiceProvider);

  return DreamYogaLaunchGate(
    waitForSessionReady: guard.waitForSessionReady,
    readCurrentBrand: () => ref.read(dreamYogaBrandKeyProvider),
    readCurrentAccountId: () => guard.confirmedAccountId,
    readAuthEpoch: () => guard.currentAuthEpoch,
    fetchLiveFeatures: communityRepo.fetchFeatures,
    fetchLiveConfig: repository.fetchConfig,
    fetchLiveSettings: repository.fetchSettings,
    fetchLiveNightSession: repository.fetchNightSession,
    cancelWbtbNotification: notifications.cancelWbtb,
    cancelAllDreamYogaNotifications: notifications.cancelAll,
    now: ref.watch(dreamYogaClockProvider),
  );
});

// -----------------------------------------------------------------------------
// Providers de datos vinculados a cuenta activa + `_accountGeneration` + guardia
// -----------------------------------------------------------------------------

final dreamYogaConfigProvider =
    AsyncNotifierProvider<DreamYogaConfigNotifier, DreamYogaConfig>(
      DreamYogaConfigNotifier.new,
      retry: (_, _) => null,
    );

class DreamYogaConfigNotifier extends AsyncNotifier<DreamYogaConfig> {
  int _accountGeneration = 0;

  @override
  Future<DreamYogaConfig> build() async {
    final userId = ref.watch(
      meProvider.select((s) => s.value?.id.trim() ?? ''),
    );
    final brand = ref.watch(dreamYogaBrandKeyProvider);
    final repository = ref.watch(dreamYogaRepositoryProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final generation = ++_accountGeneration;

    await guard.waitForSessionReady();
    if (!ref.mounted || generation != _accountGeneration) {
      throw const UnauthorizedError();
    }

    try {
      final config = await repository.fetchConfig();
      if (userId.isNotEmpty) {
        await repository.writeCachedConfig(
          config,
          accountId: userId,
          brandKey: brand,
        );
      }
      return config;
    } on NetworkConnectionError {
      final cached = repository.readCachedConfig(
        accountId: userId,
        brandKey: brand,
      );
      if (cached != null) return cached;
      rethrow;
    } on TimeoutError {
      final cached = repository.readCachedConfig(
        accountId: userId,
        brandKey: brand,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<void> refresh() async {
    final generation = _accountGeneration;
    final userId = ref.read(meProvider).value?.id.trim() ?? '';
    final brand = ref.read(dreamYogaBrandKeyProvider);
    final guard = ref.read(dreamYogaSessionGuardProvider);
    await guard.waitForSessionReady();
    final config = await ref.read(dreamYogaRepositoryProvider).fetchConfig();
    if (!ref.mounted || generation != _accountGeneration) return;
    if (userId.isNotEmpty) {
      await ref
          .read(dreamYogaRepositoryProvider)
          .writeCachedConfig(config, accountId: userId, brandKey: brand);
    }
    state = AsyncData(config);
  }
}

final dreamYogaSettingsProvider =
    AsyncNotifierProvider<DreamYogaSettingsNotifier, DreamYogaUserSettings>(
      DreamYogaSettingsNotifier.new,
      retry: (_, _) => null,
    );

class DreamYogaSettingsNotifier extends AsyncNotifier<DreamYogaUserSettings> {
  int _accountGeneration = 0;

  @override
  Future<DreamYogaUserSettings> build() async {
    final userId = ref.watch(
      meProvider.select((s) => s.value?.id.trim() ?? ''),
    );
    final brand = ref.watch(dreamYogaBrandKeyProvider);
    final repository = ref.watch(dreamYogaRepositoryProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final generation = ++_accountGeneration;

    await guard.waitForSessionReady();
    if (!ref.mounted || generation != _accountGeneration) {
      throw const UnauthorizedError();
    }

    try {
      final settings = await repository.fetchSettings();
      if (userId.isNotEmpty) {
        await repository.writeCachedSettings(
          settings,
          accountId: userId,
          brandKey: brand,
        );
      }
      return settings;
    } on NetworkConnectionError {
      final cached = repository.readCachedSettings(
        accountId: userId,
        brandKey: brand,
      );
      if (cached != null) return cached;
      rethrow;
    } on TimeoutError {
      final cached = repository.readCachedSettings(
        accountId: userId,
        brandKey: brand,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<DreamYogaUserSettings> updateSettings(
    UpdateDreamYogaUserSettingsInput input,
  ) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }

    final generation = _accountGeneration;
    final brand = ref.read(dreamYogaBrandKeyProvider);
    final repository = ref.read(dreamYogaRepositoryProvider);

    final updated = await repository.updateSettings(input);
    if (!ref.mounted ||
        generation != _accountGeneration ||
        guard.isAwaitingMeConfirmation ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        guard.confirmedAccountId != activeAccountId) {
      return updated;
    }

    await repository.writeCachedSettings(
      updated,
      accountId: activeAccountId,
      brandKey: brand,
    );
    state = AsyncData(updated);

    final notifications = ref.read(dreamYogaNotificationsServiceProvider);
    if (!updated.wbtbOptIn || updated.wbtbSafetyAcknowledgedAt == null) {
      await notifications.cancelWbtb();
    }
    if (!ref.mounted ||
        guard.isAwaitingMeConfirmation ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        guard.confirmedAccountId != activeAccountId) {
      return updated;
    }
    final config = ref.read(dreamYogaConfigProvider).value;
    if (config != null) {
      await notifications.syncSlidingWindow(
        config: config,
        settings: updated,
        accountId: activeAccountId,
        brand: brand,
        force: true,
      );
    }
    return updated;
  }
}

final dreamYogaEntriesProvider =
    AsyncNotifierProvider<DreamYogaEntriesNotifier, DreamYogaEntriesPage>(
      DreamYogaEntriesNotifier.new,
      retry: (_, _) => null,
    );

class DreamYogaEntriesNotifier extends AsyncNotifier<DreamYogaEntriesPage> {
  int _accountGeneration = 0;

  bool _isStale(int generation, String expectedAccountId, int expectedEpoch) {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    return !ref.mounted ||
        generation != _accountGeneration ||
        guard.isAwaitingMeConfirmation ||
        guard.currentAuthEpoch != expectedEpoch ||
        guard.confirmedAccountId != expectedAccountId;
  }

  @override
  Future<DreamYogaEntriesPage> build() async {
    final _ = ref.watch(meProvider.select((s) => s.value?.id.trim() ?? ''));
    final repository = ref.watch(dreamYogaRepositoryProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final generation = ++_accountGeneration;

    await guard.waitForSessionReady();
    if (!ref.mounted || generation != _accountGeneration) {
      return const DreamYogaEntriesPage(items: []);
    }
    return repository.fetchEntries();
  }

  Future<void> refresh({
    String? q,
    DreamLucidityLevel? lucidityLevel,
    DreamSignCategory? signCategory,
    String? from,
    String? to,
  }) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    await guard.waitForSessionReady();
    if (guard.isAwaitingMeConfirmation) return;

    final generation = _accountGeneration;
    final accountId = guard.confirmedAccountId;
    final epoch = guard.currentAuthEpoch;
    final page = await ref
        .read(dreamYogaRepositoryProvider)
        .fetchEntries(
          q: q,
          lucidityLevel: lucidityLevel,
          signCategory: signCategory,
          from: from,
          to: to,
        );
    if (_isStale(generation, accountId, epoch)) return;
    state = AsyncData(page);
  }

  Future<void> loadMore() async {
    final current = state.value;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || cursor.isEmpty) return;

    final guard = ref.read(dreamYogaSessionGuardProvider);
    await guard.waitForSessionReady();
    if (guard.isAwaitingMeConfirmation) return;

    final generation = _accountGeneration;
    final accountId = guard.confirmedAccountId;
    final epoch = guard.currentAuthEpoch;
    final nextPage = await ref
        .read(dreamYogaRepositoryProvider)
        .fetchEntries(cursor: cursor);
    if (_isStale(generation, accountId, epoch)) return;

    final existingIds = current.items.map((e) => e.id).toSet();
    final merged = <DreamYogaEntry>[
      ...current.items,
      ...nextPage.items.where((item) => !existingIds.contains(item.id)),
    ];
    state = AsyncData(
      DreamYogaEntriesPage(items: merged, nextCursor: nextPage.nextCursor),
    );
  }

  Future<DreamYogaEntry> createEntry(
    CreateDreamYogaEntryInput input, {
    String? draftAudioPath,
    String? draftId,
  }) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }

    final generation = _accountGeneration;
    final voice = ref.read(dreamVoiceCaptureServiceProvider);
    final created = await ref
        .read(dreamYogaRepositoryProvider)
        .createEntry(input);

    bool isSameSession() =>
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId;

    if (draftAudioPath != null &&
        draftAudioPath.isNotEmpty &&
        isSameSession()) {
      voice.markEntrySaving(created.id);
      try {
        // DY-03: guarda vínculo durable antes de renombrar para sobrevivir cierres.
        await voice.recordPendingDraftAttachment(
          accountId: activeAccountId,
          draftPath: draftAudioPath,
          entryId: created.id,
        );
        await voice.attachDraftAudioToEntry(
          accountId: activeAccountId,
          draftPath: draftAudioPath,
          entryId: created.id,
          draftId: draftId,
          isSessionValid: isSameSession,
        );
      } finally {
        voice.unmarkEntrySaving(created.id);
      }
    }

    if (_isStale(generation, activeAccountId, startEpoch) ||
        guard.sessionGeneration != startGen) {
      return created;
    }
    final current = state.value ?? const DreamYogaEntriesPage(items: []);
    state = AsyncData(
      DreamYogaEntriesPage(
        items: [created, ...current.items.where((e) => e.id != created.id)],
        nextCursor: current.nextCursor,
      ),
    );
    return created;
  }

  Future<DreamYogaEntry> updateEntry(
    String entryId,
    UpdateDreamYogaEntryInput input,
  ) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }

    final generation = _accountGeneration;
    final updated = await ref
        .read(dreamYogaRepositoryProvider)
        .updateEntry(entryId, input);
    if (_isStale(generation, activeAccountId, startEpoch) ||
        guard.sessionGeneration != startGen) {
      return updated;
    }

    final current = state.value ?? const DreamYogaEntriesPage(items: []);
    state = AsyncData(
      DreamYogaEntriesPage(
        items: current.items
            .map((item) => item.id == entryId ? updated : item)
            .toList(),
        nextCursor: current.nextCursor,
      ),
    );
    return updated;
  }

  /// Borra la entrada en el servidor y, solo tras confirmación y con la misma
  /// sesión vigente, elimina el audio local.
  Future<void> deleteEntry(String entryId) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }

    final generation = _accountGeneration;
    await ref.read(dreamYogaRepositoryProvider).deleteEntry(entryId);
    bool isSameSession() =>
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId;

    if (isSameSession()) {
      await ref
          .read(dreamVoiceCaptureServiceProvider)
          .deleteAudioForEntry(
            accountId: activeAccountId,
            entryId: entryId,
            isSessionValid: isSameSession,
          );
    }

    if (_isStale(generation, activeAccountId, startEpoch) ||
        guard.sessionGeneration != startGen) {
      return;
    }
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        DreamYogaEntriesPage(
          items: current.items.where((item) => item.id != entryId).toList(),
          nextCursor: current.nextCursor,
        ),
      );
    }
  }
}

final dreamYogaProspectiveDayProvider = AsyncNotifierProvider.family<
  DreamYogaProspectiveDayNotifier,
  DreamYogaProspectiveDay?,
  String
>(DreamYogaProspectiveDayNotifier.new, retry: (_, _) => null);

class DreamYogaProspectiveDayNotifier
    extends AsyncNotifier<DreamYogaProspectiveDay?> {
  DreamYogaProspectiveDayNotifier(this.practiceDate);

  final String practiceDate;
  int _accountGeneration = 0;

  @override
  Future<DreamYogaProspectiveDay?> build() async {
    final _ = ref.watch(meProvider.select((s) => s.value?.id.trim() ?? ''));
    final repository = ref.watch(dreamYogaRepositoryProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final generation = ++_accountGeneration;

    await guard.waitForSessionReady();
    if (!ref.mounted || generation != _accountGeneration) return null;
    return repository.fetchProspectiveDay(practiceDate);
  }

  Future<DreamYogaProspectiveDay> ensureDay() async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }
    final generation = _accountGeneration;
    final day = await ref
        .read(dreamYogaRepositoryProvider)
        .ensureProspectiveDay(practiceDate);
    if (ref.mounted &&
        generation == _accountGeneration &&
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId) {
      state = AsyncData(day);
    }
    return day;
  }

  Future<DreamYogaProspectiveDay> updateTarget(
    String targetId,
    DreamProspectiveTargetStatus status,
  ) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }
    final generation = _accountGeneration;
    final day = await ref
        .read(dreamYogaRepositoryProvider)
        .updateProspectiveTarget(practiceDate, targetId, status);
    if (ref.mounted &&
        generation == _accountGeneration &&
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId) {
      state = AsyncData(day);
    }
    return day;
  }

  Future<DreamYogaProspectiveDay> replaceDay(
    ReplaceDreamProspectiveDayInput input,
  ) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }
    final generation = _accountGeneration;
    final day = await ref
        .read(dreamYogaRepositoryProvider)
        .replaceProspectiveDay(practiceDate, input);
    if (ref.mounted &&
        generation == _accountGeneration &&
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId) {
      state = AsyncData(day);
    }
    return day;
  }

  Future<DreamYogaProspectiveDay> incrementDaytimeCheck() async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }
    final generation = _accountGeneration;
    final day = await ref
        .read(dreamYogaRepositoryProvider)
        .incrementDaytimeCheck(practiceDate);
    if (ref.mounted &&
        generation == _accountGeneration &&
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId) {
      state = AsyncData(day);
    }
    return day;
  }
}

final dreamYogaNightSessionProvider = AsyncNotifierProvider.family<
  DreamYogaNightSessionNotifier,
  DreamYogaNightSession?,
  String
>(DreamYogaNightSessionNotifier.new, retry: (_, _) => null);

class DreamYogaNightSessionNotifier
    extends AsyncNotifier<DreamYogaNightSession?> {
  DreamYogaNightSessionNotifier(this.practiceDate);

  final String practiceDate;
  int _accountGeneration = 0;

  @override
  Future<DreamYogaNightSession?> build() async {
    final _ = ref.watch(meProvider.select((s) => s.value?.id.trim() ?? ''));
    final repository = ref.watch(dreamYogaRepositoryProvider);
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final generation = ++_accountGeneration;

    await guard.waitForSessionReady();
    if (!ref.mounted || generation != _accountGeneration) return null;
    return repository.fetchNightSession(practiceDate);
  }

  Future<DreamYogaNightSession> upsertSession(
    UpsertDreamYogaNightSessionInput input,
  ) async {
    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    await guard.waitForSessionReady();
    final activeAccountId = guard.confirmedAccountId;
    if (guard.isAwaitingMeConfirmation ||
        activeAccountId.isEmpty ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen ||
        (startAccountId.isNotEmpty && startAccountId != activeAccountId)) {
      throw const UnauthorizedError();
    }
    final generation = _accountGeneration;
    final session = await ref
        .read(dreamYogaRepositoryProvider)
        .upsertNightSession(practiceDate, input);
    final sameSession =
        ref.mounted &&
        generation == _accountGeneration &&
        !guard.isAwaitingMeConfirmation &&
        guard.currentAuthEpoch == startEpoch &&
        guard.sessionGeneration == startGen &&
        guard.confirmedAccountId == activeAccountId;
    if (sameSession) {
      state = AsyncData(session);
      if (!session.wbtbPlanned) {
        await ref.read(dreamYogaNotificationsServiceProvider).cancelWbtb();
      }
    }
    return session;
  }
}

final dreamYogaPatternsProvider =
    FutureProvider.family<DreamYogaPatternsSummary, int>((ref, days) async {
      final _ = ref.watch(meProvider.select((s) => s.value?.id.trim() ?? ''));
      final guard = ref.watch(dreamYogaSessionGuardProvider);
      await guard.waitForSessionReady();
      return ref.watch(dreamYogaRepositoryProvider).fetchPatterns(days: days);
    });
