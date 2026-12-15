// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:io';

import 'package:medito/config/brand.dart';
import 'package:medito/config/brand_firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:medito/services/export/practice_export.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/theme/app_theme.dart';
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/providers/locale_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/providers/theme_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/services/notifications/firebase_notifications_service.dart';
import 'package:medito/constants/strings/analytics_event_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/utils/notification_permission_flow.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:medito/services/analytics/crashlytics_service.dart';
import 'package:medito/services/analytics/meta_sdk_service.dart';
import 'package:medito/services/history/app_history_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:medito/src/audio_pigeon.g.dart';
import 'package:audio_service/audio_service.dart';
import 'package:medito/providers/player/ios_audio_handler.dart';
import 'package:medito/utils/audio_session_tracker.dart';
import 'package:medito/utils/current_localizations.dart';
import 'package:medito/utils/health_sync_queue.dart';
import 'package:medito/services/timer/ios_timer_run_store.dart';
import 'package:medito/services/timer/timer_shortcuts_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/stats_updater.dart';
import 'package:medito/views/splash_view.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/deep_link_service.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/services/reminders/reminder_launch_action.dart';
import 'package:medito/views/dream_yoga/dream_yoga_hub_screen.dart';
// ignore: depend_on_referenced_packages
import 'package:device_preview/device_preview.dart';
import 'package:medito/config/debug_options.dart';
import 'scaffold_messenger_key.dart';
import 'app_globals.dart';
import 'package:medito/widgets/maintenance_checker_widget.dart';
import 'package:medito/views/settings/sign_up_log_in_screen.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:medito/mock/mock_auth_api_service.dart';
import 'package:medito/mock/mock_donation_api_service.dart';
import 'package:medito/providers/stripe/payment_providers.dart';
import 'package:medito/providers/stripe/payment_service_provider.dart';

// Completer used as both the guard and the barrier for duplicate main() calls.
// It is set synchronously before any await, so a second call always finds it non-null.
Completer<void>? _initCompleter;

Future<void> _configureStripe() async {
  // Configure Stripe settings - publishableKey and merchantIdentifier will be set from backend config
  Stripe.urlScheme = brandUrlScheme();

  // Note: Stripe.instance.applySettings() and merchantIdentifier will be set after
  // publishableKey is set from the backend config in PaymentServiceProvider.getPaymentConfig()
}

void main() async {
  if (_initCompleter != null) {
    AppLogger.d('MAIN', 'App already initialized, skipping main()');
    await _initCompleter!.future;
    return;
  }
  _initCompleter = Completer<void>();

  AppLogger.d('MAIN', 'Starting app initialization');

  // device_preview 3.0 simulates device metrics by installing its own
  // WidgetsBinding, so it has to run before any other binding is created —
  // ensureInitialized() below is then a no-op that returns this binding.
  // No-op in release builds; the simulation is driven from the "device_preview"
  // tab in Flutter DevTools, not from in-app UI.
  DevicePreview.enable(enabled: DebugOptions.enableDevicePreview);

  WidgetsFlutterBinding.ensureInitialized();
  // Borra las copias exportadas que ya cumplieron su plazo.
  unawaited(PracticeExport.cleanupExpiredCopies());

  // Google Sans ships under the SIL Open Font License 1.1, which requires the
  // license notice to travel with the app. Register it so it's included in the
  // in-app licenses page (Advanced > Licenses / showLicensePage).
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/google-sans/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Google Sans'], ofl);
  });

  if (isMockMode) {
    AppLogger.d('MAIN', 'Mock mode: skipping Firebase, Stripe, Meta SDK');
  }

  var prefs = await initializeSharedPreferences();

  try {
    final packageInfo = await PackageInfo.fromPlatform();
    await AppHistoryService.recordCurrentVersion(
      prefs,
      version: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
    );
  } catch (e) {
    AppLogger.w('MAIN', 'Failed to record version history: $e');
  }

  // ATT denial and consent flows previously wrote to 'analytics_enabled'
  // while the settings screen wrote to 'analytics_firebase_enabled'.
  // Consolidate: if the old key was set to false, honour that opt-out.
  const legacyKey = 'analytics_enabled';
  if (prefs.containsKey(legacyKey)) {
    final legacyValue = prefs.getBool(legacyKey)!;
    if (!legacyValue) {
      await prefs.setBool(
        SharedPreferenceConstants.analyticsFirebaseEnabled,
        false,
      );
    }
    await prefs.remove(legacyKey);
  }

  // One-time detection pass for users who had daily_reminder_enabled=true but
  // never actually granted POST_NOTIFICATIONS (the old flow requested
  // SCHEDULE_EXACT_ALARM instead, which isn't needed and blocked many users).
  // We flag them here; HomeView will prompt them immediately on first render.
  const notifPermissionMigrationKey = 'notif_permission_migration_v1';
  if (!(prefs.getBool(notifPermissionMigrationKey) ?? false)) {
    await prefs.setBool(notifPermissionMigrationKey, true);
    final remindersEnabled =
        prefs.getBool(SharedPreferenceConstants.dailyReminderEnabled) ?? false;
    if (remindersEnabled) {
      final notifStatus = await Permission.notification.status;
      if (!notifStatus.isGranted) {
        await prefs.setBool(
          SharedPreferenceConstants.notifPermissionFixNeeded,
          true,
        );
      }
    }
  }

  // Users who declined the reminder permission before the fix still read as
  // "reminders on"; see repairReminderFlagOnce.
  await repairReminderFlagOnce(
    prefs,
    isGranted: () async => (await Permission.notification.status).isGranted,
  );

  if (!(isMockMode || !firebaseEnabled)) {
    // Inicializa Firebase solo si la marca cuenta con credenciales reales.
    // En iOS, AppDelegate pudo haberlo configurado de forma nativa.
    try {
      final firebaseReady = await BrandFirebaseOptions.initializeIfConfigured();
      if (firebaseReady) {
        final analyticsEnabled =
            prefs.getBool(SharedPreferenceConstants.analyticsFirebaseEnabled) ??
            true;
        if (analyticsEnabled) {
          await CrashlyticsService().initialize();
        } else {
          // Explicitly disable Crashlytics collection so the SDK doesn't
          // phone home even though Firebase core is initialised.
          await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
            false,
          );
        }
      }
    } catch (e) {
      AppLogger.e('MAIN', 'Firebase initialization failed: $e');
      // Continue without Firebase - app should still work offline
    }
  }

  if (!isMockMode) {
    if (donationsEnabled) await _configureStripe();

    // Initialize Meta (Facebook) App Events
    // init() now checks the analyticsMetaEnabled preference internally
    // and skips SDK construction when disabled.
    await MetaSdkService.instance.init();
    AppLogger.d('MAIN', 'Meta SDK init complete');
  }

  await initializeAudioService();

  usePathUrlStrategy();

  _initCompleter?.complete();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (isMockMode) ...[
          donationServiceProvider.overrideWith(
            (ref) => MockDonationApiService(),
          ),
          paymentServiceProvider.overrideWith(
            (ref) => MockPaymentServiceImpl(),
          ),
          authRepositoryProvider.overrideWith((ref) async {
            return AuthRepositoryImpl(
              preferences: prefs,
              authService: MockAuthApiService(),
            );
          }),
        ],
      ],
      child: const ParentWidget(),
    ),
  );
}

void setupAudioCallback() {
  MeditoAudioServiceCallbackApi.setUp(AudioStateProvider(audioStateNotifier));
}

Future<void> initializeAudioService() async {
  if (Platform.isAndroid) {
    setupAudioCallback();
  } else if (Platform.isIOS) {
    iosAudioHandler = await AudioService.init(
      builder: () => IosAudioHandler(),
      config: const AudioServiceConfig(
        fastForwardInterval: Duration(seconds: 15),
        rewindInterval: Duration(seconds: 15),
      ),
    );
  }
}

class ParentWidget extends ConsumerStatefulWidget {
  static final String _title = brandAppName();

  const ParentWidget({super.key});

  @override
  ConsumerState<ParentWidget> createState() => _ParentWidgetState();
}

class _ParentWidgetState extends ConsumerState<ParentWidget>
    with WidgetsBindingObserver {
  DeepLinkService? _deepLinkService;

  @override
  void initState() {
    super.initState();
    _setUpSystemUi();
    WidgetsBinding.instance.addObserver(this);
    // Registra el manejador de toques de Yoga de los Sueños de forma incondicional
    // al arranque (funciona con o sin Firebase y en cualquier orden de inicio).
    ReminderLaunchAction.dreamYogaTapHandler = _onDreamYogaNotificationTap;
    unawaited(_recoverPreviousSession());
  }

  void _onDreamYogaNotificationTap(DreamYogaNotificationPayload payload) {
    unawaited(_handleDreamYogaNotificationTap(payload));
  }

  Future<void> _handleDreamYogaNotificationTap(
    DreamYogaNotificationPayload payload,
  ) async {
    if (!appReadyCompleter.isCompleted) {
      try {
        await appReadyCompleter.future.timeout(const Duration(seconds: 10));
      } on TimeoutException {
        AppLogger.w(
          'DREAM_YOGA',
          'Timed out waiting for appReady before Dream Yoga tap navigation',
        );
      }
    }
    if (!mounted) return;
    final nav = navigatorKey.currentState;
    final ctx = nav?.context;
    await handleDreamYogaNotificationTap(
      ref: ref,
      payload: payload,
      navigator: nav,
      messenger: scaffoldMessengerKey.currentState,
      l10n: ctx != null ? AppLocalizations.of(ctx) : null,
    );
  }

  /// If a previous run was force-quit mid-session and sent no event, recover
  /// it as an audio_session_abandoned now (before any new session starts).
  /// Completions that finished while the app was dead must win over the
  /// replay, or one session is reported both completed and abandoned. iOS
  /// holds them in a queue Dart can drain first; Android pushes them from
  /// MainActivity.onResume at its own pace, so the replay waits for them.
  ///
  /// Timers keep their own run store (§4.6): on iOS Dart recovers a session
  /// that was cut and saves it once («Guardamos tu sesión…»); on Android the
  /// native service does it and only guided sessions are replayed here.
  Future<void> _recoverPreviousSession() async {
    if (Platform.isIOS) {
      await processPendingCompletedTracks();
      await _recoverTimerRuns();
      await AudioSessionTracker.instance.replayIfAbandoned();
    } else {
      await AudioSessionTracker.instance.replayIfAbandoned(
        completionGrace: const Duration(seconds: 10),
      );
    }
    unawaited(HealthSyncQueue.flush());
    unawaited(TimerShortcutsService.refresh());
  }

  Future<void> _recoverTimerRuns() async {
    try {
      final recovered = await IosTimerRunStore.instance.recoverTimerRuns();
      if (recovered == null) return;
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            currentLocalizations().timerRecoveredSession(recovered.minutes),
          ),
        ),
      );
    } catch (error) {
      AppLogger.e('TIMER', 'No se pudo recuperar la sesión', error);
    }
  }

  void _setUpSystemUi() {
    // Set default system UI style - will be updated in build method when theme is available
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _updateSystemUiForTheme(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final brightness = MediaQuery.of(context).platformBrightness;
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system && brightness == Brightness.dark);

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    if (ReminderLaunchAction.dreamYogaTapHandler ==
        _onDreamYogaNotificationTap) {
      ReminderLaunchAction.dreamYogaTapHandler = null;
    }
    _deepLinkService?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    // Close auth state stream controller to prevent memory leaks
    disposeAuthStateController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = ref.watch(authRepositoryProvider);

    return authRepo.when(
      loading: () => const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      error: (error, stack) => MaterialApp(
        home: Scaffold(body: Center(child: Text('Error initializing: $error'))),
      ),
      data: (_) {
        // Initialize deep link service once we have context
        if (_deepLinkService == null) {
          _deepLinkService = DeepLinkService(ref: ref, context: context);
          _deepLinkService!.initialize();
        }

        // Initialize auth state listener to handle navigation on force logout
        ref.watch(authStateListenerProvider);
        ref.watch(dreamYogaSessionGuardProvider);
        ref.listen(meProvider, (previous, next) {
          final prevId = previous?.value?.id.trim() ?? '';
          final nextId = next.value?.id.trim() ?? '';
          if (nextId.isNotEmpty && nextId != prevId) {
            unawaited(syncDreamYogaLifecycle(ref));
          }
        });

        // Listen for auth state events that require navigation
        ref.listen<AsyncValue<AuthStateEvent>>(
          authStateStreamProvider,
          (_, state) => state.whenData((event) {
            switch (event) {
              case AuthStateEvent.forceLogout:
                ref.invalidate(meProvider);
                _handleForceLogout();
                break;
            }
          }),
        );

        final locale = ref.watch(localeProvider);
        final themeMode = ref.watch(themeProvider);

        // Update system UI to match current theme
        _updateSystemUiForTheme(context);

        return MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.8,
          maxScaleFactor: 1.5,
          child: MaintenanceChecker(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: scaffoldMessengerKey,
              navigatorKey: navigatorKey,
              theme: appTheme(context, ThemeMode.light),
              darkTheme: appTheme(context, ThemeMode.dark),
              themeMode: themeMode,
              title: ParentWidget._title,
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              initialRoute: '/',
              routes: {
                '/': (context) => const SplashView(),
                if (emailLoginEnabled)
                  SignUpLogInPage.routeName: (context) => const SignUpLogInPage(
                    source: AnalyticsEventConstants.sourceDeeplink,
                  ),
              },
              onGenerateRoute: (settings) {
                if (settings.name != SignUpLogInPage.routeName) return null;
                return MaterialPageRoute<void>(
                  settings: const RouteSettings(name: '/'),
                  builder: (_) => const SplashView(),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _onAppForegrounded();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      // Analytics: leaving the app abandons a paused session. A session that is
      // actively playing keeps going in the background (screen-off mid-
      // meditation is normal), so the tracker only fires when not playing.
      unawaited(AudioSessionTracker.instance.onAppBackgrounded());
    }
  }

  void _onAppForegrounded() async {
    if (Platform.isIOS) unawaited(_recoverTimerRuns());
    unawaited(HealthSyncQueue.flush());
    ref.read(firebaseMessagingProvider).ref.read(reminderProvider).clearBadge();
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(SharedPreferenceConstants.isLoggedIn) == true &&
        !prefs.containsKey(SharedPreferenceConstants.serverUserId)) {
      ref.invalidate(meProvider);
      await ref.read(meProvider.future);
      if (!mounted) return;
    }
    ref.read(statsProvider.notifier).refresh();
    unawaited(syncDreamYogaLifecycle(ref));

    // Diagnose token state for debug purposes
    _diagnoseSecurity();

    _refreshAuthToken();

    if (Platform.isIOS) {
      // Process any pending track completions when app comes back to foreground
      processPendingCompletedTracks().then((processedCount) {
        if (processedCount > 0) {
          AppLogger.d(
            'STATS',
            'Processed $processedCount pending tracks on foreground',
          );
        }
      });
    }
  }

  Future<void> _diagnoseSecurity() async {
    try {
      // Get the HTTP service instance
      final httpService = HttpApiService();

      // Run diagnostic
      AppLogger.d('SECURITY', 'Running security diagnostic on app foreground');
      await httpService.diagnoseSecurity();
    } catch (e) {
      AppLogger.e('SECURITY', 'Error running security diagnostic', e);
    }
  }

  Future<void> _refreshAuthToken() async {
    try {
      final authRepository = ref.read(authRepositorySyncProvider);
      // The repository's getToken method will only refresh if token is expired
      if (authRepository.currentUser != null) {
        if (await authRepository.isLoggedIn()) {
          AppLogger.d('AUTH', 'Checking auth token after app foregrounded');
          await authRepository.getToken();
        }
      }
    } catch (e) {
      AppLogger.e('AUTH', 'Error with auth token on foreground', e);
      // Don't reset auth state here - let normal API calls handle auth errors
    }
  }

  // Handle force logout in UI layer
  void _handleForceLogout() {
    appReadyCompleter = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const SplashView(recoverSession: true),
          settings: const RouteSettings(name: SplashView.routeName),
        ),
        (_) => false,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
}
