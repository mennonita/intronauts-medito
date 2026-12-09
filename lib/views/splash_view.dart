// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/config/brand_firebase_options.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/constants/strings/analytics_event_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/root/root_combine_provider.dart';
import 'package:medito/providers/stripe/payment_service_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/services/account/account_service.dart';
import 'package:medito/services/account/playback_account.dart';
import 'package:medito/services/analytics/apple_ads_attribution_service.dart';
import 'package:medito/services/analytics/crashlytics_service.dart';
import 'package:medito/services/analytics/firebase_analytics_service.dart';
import 'package:medito/services/analytics/meta_sdk_service.dart';
import 'package:medito/services/analytics/play_install_referrer_service.dart';
import 'package:medito/services/deep_link_service.dart';
import 'package:medito/services/network/header_service.dart';
import 'package:medito/services/notifications/push_token_registrar.dart';
import 'package:medito/services/timer/startup_timer_route.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/app_globals.dart' show appReadyCompleter;
import 'package:medito/views/bottom_navigation/bottom_navigation_bar_view.dart';
import 'package:medito/views/downloads/downloads_view.dart';
import 'package:medito/views/splash_welcome_layout.dart';
import 'package:medito/views/onboarding/onboarding_pager_screen.dart';
import 'package:medito/views/root/root_page_view.dart';
import 'package:medito/views/settings/sign_up_log_in_screen.dart';
import 'package:medito/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashView extends ConsumerStatefulWidget {
  const SplashView({super.key, this.recoverSession = false});

  final bool recoverSession;

  // Static route name for navigation
  static const routeName = 'SplashView';

  @override
  SplashViewState createState() => SplashViewState();
}

class SplashViewState extends ConsumerState<SplashView>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  var _showAccountButtons = false;
  var _isLoading = true;
  var _isSigningIn = false;
  bool _recoveryAttempted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialiseApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // When app is resumed, try to refresh token silently without showing loader
      _checkAuthStatusOnResume();
    }
  }

  Future<void> _checkAuthStatusOnResume() async {
    try {
      var auth = ref.read(authRepositorySyncProvider);
      if (auth.currentUser != null) {
        AppLogger.d(
          'SPLASH',
          'Current user before resume check: ${auth.currentUser}',
        );

        if (await auth.isLoggedIn()) {
          AppLogger.d('SPLASH', 'Checking auth status on resume');
          // getToken will only refresh if the current token is expired
          try {
            await auth.getToken();
            AppLogger.i(
              'SPLASH',
              'Token refresh successful on resume, current user: ${auth.currentUser}',
            );
            AppLogger.i(
              'SPLASH',
              'User email after resume: ${auth.getUserEmail()}',
            );
            final activeUserId =
                ref.read(meProvider).value?.id.trim() ??
                ref
                    .read(sharedPreferencesProvider)
                    .getString(SharedPreferenceConstants.serverUserId)
                    ?.trim() ??
                '';
            final pushRegistrar = ref.read(pushTokenRegistrarProvider);
            if (activeUserId.isNotEmpty) {
              unawaited(pushRegistrar.onSessionReady(activeUserId));
            } else {
              unawaited(pushRegistrar.flushPendingRevoke());
            }
          } catch (e, stackTrace) {
            AppLogger.e(
              'SPLASH',
              'Token refresh failed on resume',
              e,
              stackTrace,
            );
            // Auth repository handles whether to force logout or not for different error types
          }
        }
      } else {
        AppLogger.w('SPLASH', 'No current user during resume check');
      }
    } catch (e, stackTrace) {
      AppLogger.e('SPLASH', 'Auth check on resume failed', e, stackTrace);
      // We'll let normal API calls handle auth errors if they occur
    }
  }

  Future<void> _initialiseApp() async {
    try {
      // First initialize Firebase (non-blocking when offline)
      try {
        await _initializeFirebase();
      } catch (e) {
        AppLogger.w(
          'SPLASH',
          'Firebase initialization failed, continuing offline: $e',
        );
        // Continue without Firebase - app should still work offline
      }

      // Then initialize Firebase Analytics separately (non-blocking when offline)
      try {
        await _initializeAnalytics();
      } catch (e) {
        AppLogger.w(
          'SPLASH',
          'Analytics initialization failed, continuing offline: $e',
        );
        // Continue without analytics - app should still work offline
      }

      // Continue with app initialization
      await _checkAuthAndInitialize();
    } catch (e, stackTrace) {
      AppLogger.e('SPLASH', 'Error initializing app', e, stackTrace);
      CrashlyticsService().recordError(
        e,
        stackTrace,
        reason: 'SplashView: Error during initialization',
      );
      if (!mounted) return;

      setState(() {
        _showAccountButtons = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeFirebase() async {
    if (isMockMode || !firebaseEnabled) return;
    AppLogger.i('SPLASH', 'Initializing Firebase...');
    final initialized = await BrandFirebaseOptions.initializeIfConfigured()
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            AppLogger.w('SPLASH', 'Firebase initialization timed out');
            throw Exception('Firebase initialization timeout');
          },
        );
    if (initialized) {
      AppLogger.i('SPLASH', 'Firebase initialized successfully');
    } else {
      AppLogger.i('SPLASH', 'Firebase skipped (no brand credentials configured)');
    }
  }

  Future<void> _initializeAnalytics() async {
    try {
      if (!(isMockMode || !firebaseEnabled)) {
        // Initialize Firebase Analytics with consent enabled using consent mode v2
        // Don't request ATT permission yet - we'll do that later for better UX
        await FirebaseAnalyticsService()
            .initialize(requestAttPermissionImmediately: false)
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () {
                AppLogger.w(
                  'SPLASH',
                  'Firebase Analytics initialization timed out',
                );
                throw Exception('Firebase Analytics initialization timeout');
              },
            );
        AppLogger.i(
          'SPLASH',
          'Firebase Analytics initialized with consent mode v2',
        );
      }

      if (isMockMode || facebookAppId.isEmpty) return;

      // Initialize Meta SDK and log first open once
      await MetaSdkService.instance.init().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          AppLogger.w('SPLASH', 'Meta SDK initialization timed out');
          throw Exception('Meta SDK initialization timeout');
        },
      );
      await MetaSdkService.instance.logAppFirstOpenOnce().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          AppLogger.w('SPLASH', 'Meta logAppFirstOpenOnce timed out');
          // Don't throw here as this is not critical
        },
      );
    } catch (e, stackTrace) {
      // Log the error but don't prevent app startup
      AppLogger.e(
        'SPLASH',
        'Error initializing Firebase Analytics',
        e,
        stackTrace,
      );
      CrashlyticsService().recordError(
        e,
        stackTrace,
        reason: 'SplashView: Error initializing Firebase Analytics',
      );
    }
  }

  Future<void> _checkAuthAndInitialize() async {
    var auth = ref.read(authRepositorySyncProvider);

    try {
      AppLogger.i('SPLASH', 'Starting auth initialization');
      // Vacía cualquier revocación de token push pendiente de un cierre sin
      // conexión antes de abrir o recuperar la siguiente sesión (F05).
      unawaited(ref.read(pushTokenRegistrarProvider).flushPendingRevoke());
      final account = ref.read(accountServiceProvider);
      if (!account.needsReplacement) await auth.initializeUser();
      if ((widget.recoverSession || account.needsReplacement) &&
          !_recoveryAttempted) {
        _recoveryAttempted = true;
        if (account.needsReplacement || !await auth.isLoggedIn()) {
          try {
            await account.signInAnonymously();
          } catch (error) {
            AppLogger.w(
              'SPLASH',
              'Session recovery failed: ${error.runtimeType}',
            );
          }
        }
      }
      AppLogger.i(
        'SPLASH',
        'Auth initialized, has user: ${auth.currentUser != null}',
      );

      // Wait for the initial deep link check to complete before applying UTM
      // parameters. On a fresh install from Apple Search Ads the deferred deep
      // link arrives via getInitialLink(); if we apply UTM params before that
      // completes the params won't be in SharedPreferences yet.
      try {
        await DeepLinkService.initialLinkProcessed.timeout(
          const Duration(seconds: 3),
        );
      } on TimeoutException {
        AppLogger.w(
          'SPLASH',
          'Initial link processing timed out, proceeding with UTM apply',
        );
      }

      // Apply stored UTM parameters from deep links (e.g., Apple Ads)
      // This should be done after user initialization to ensure proper attribution
      try {
        await FirebaseAnalyticsService.applyStoredUtmParameters();
      } catch (e, stackTrace) {
        AppLogger.e(
          'SPLASH',
          'Error applying stored UTM parameters',
          e,
          stackTrace,
        );
      }

      // Ad installs without a deep link carry no UTMs; ask Apple (iOS) or the
      // Play install referrer (Android). Don't hold up the splash for either.
      unawaited(AppleAdsAttributionService().attributeOnce());
      unawaited(PlayInstallReferrerService().attributeOnce());

      try {
        await FirebaseAnalyticsService.applyStoredExperienceLevel();
      } catch (e, stackTrace) {
        AppLogger.e(
          'SPLASH',
          'Error applying stored experience level',
          e,
          stackTrace,
        );
      }

      try {
        await FirebaseAnalyticsService.applyStoredZenMode();
      } catch (e, stackTrace) {
        AppLogger.e('SPLASH', 'Error applying stored zen mode', e, stackTrace);
      }

      if (!mounted) return;
      final currentUser = auth.currentUser;
      final isLoggedIn = await auth.isLoggedIn();
      AppLogger.i(
        'SPLASH',
        'Auth state: ${isLoggedIn ? 'logged in' : 'not logged in'}, has email: ${currentUser?.email != null}',
      );

      if (isLoggedIn && currentUser != null) {
        AppLogger.i('SPLASH', 'Initializing services for verified user...');
        // Try to initialize services, but don't fail if network is unavailable
        try {
          // Watchdog: services init is best-effort, so never let it pin the
          // user to the splash screen. Individual SDK calls can stall far
          // beyond their own timeouts on degraded networks (each HTTP
          // attempt burns up to 30s and the auth-refresh retries stack), and
          // a hung native call would otherwise block launch forever. On
          // timeout we take the same offline fallback as any other failure.
          await _initializeServices().timeout(const Duration(seconds: 20));
          AppLogger.i('SPLASH', 'Services initialized');

          if (!mounted) return;
          if (_recoveryAttempted) ref.invalidate(favoritesNotifierProvider);

          AppLogger.i('SPLASH', 'Navigation to main app...');
          if (!appReadyCompleter.isCompleted) appReadyCompleter.complete();
          final navigator = Navigator.of(context);
          final firstScreen = navigator.pushReplacement(
            MaterialPageRoute(
              builder: (context) =>
                  const RootPageView(firstChild: BottomNavigationBarView()),
            ),
          );
          unawaited(StartupTimerRoute.runOnce(navigator));
          await firstScreen;
        } catch (e) {
          // If services initialization fails (likely due to network issues),
          // navigate to downloads view for offline access
          AppLogger.w(
            'SPLASH',
            'Services initialization failed, going offline: $e',
          );
          if (!mounted) return;

          showSnackBar(context, AppLocalizations.of(context)!.offlineMode);

          if (!appReadyCompleter.isCompleted) appReadyCompleter.complete();
          await _openDownloads(isRoot: true, replace: true);
        }
      } else {
        AppLogger.i('SPLASH', 'No verified user, showing auth buttons');
        if (!mounted) return;
        setState(() {
          _showAccountButtons = true;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e(
        'SPLASH',
        'Error in _checkAuthAndInitialize, navigating to DownloadsView',
        e,
        stackTrace,
      );
      CrashlyticsService().recordError(
        e,
        stackTrace,
        reason:
            'SplashView: Error in _checkAuthAndInitialize, navigating to DownloadsView',
      );
      if (!mounted) return;

      setState(() {
        _showAccountButtons = true;
        _isLoading = false;
      });

      showSnackBar(context, AppLocalizations.of(context)!.offlineMode);

      await _openDownloads(isRoot: false, replace: false);
      if (!appReadyCompleter.isCompleted) appReadyCompleter.complete();
    }
  }

  Future<void> _handleAnonymousSignIn() async {
    setState(() => _isSigningIn = true);
    final account = ref.read(accountServiceProvider);

    try {
      await account.signInAnonymously();

      if (widget.recoverSession) {
        if (mounted) await _checkAuthAndInitialize();
        return;
      }

      await _initializeServices().timeout(const Duration(seconds: 20));

      if (!mounted) return;

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const OnboardingPagerScreen()),
      );
    } on EmailExistsError catch (_) {
      if (!mounted) return;

      if (!emailLoginEnabled) {
        await _showOfflineDownloads();
        return;
      }

      final shouldUseExistingAccount = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => MeditoDialog(
          title: AppLocalizations.of(context)!.emailExistsDialogTitle,
          content: MeditoDialogBody(
            AppLocalizations.of(context)!.emailExistsDialogMessage,
          ),
          actions: [
            MeditoDialogSecondaryButton(
              label: AppLocalizations.of(
                context,
              )!.emailExistsContinueNewAccount,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            MeditoDialogPrimaryButton(
              label: AppLocalizations.of(context)!.emailExistsSignInWithEmail,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );

      if (!mounted) return;

      if (emailLoginEnabled && shouldUseExistingAccount == true) {
        await Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (context) => const SignUpLogInPage(
                  source: AnalyticsEventConstants.sourceSplash,
                ),
              ),
            )
            .then((value) {
              if (value == true) {
                _checkAuthAndInitialize();
              }
            });
      } else {
        // User wants to continue with a new account
        // Clear the stored client ID so a new one will be generated
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(SharedPreferenceConstants.userId);
        // Try signing in anonymously again
        await _handleAnonymousSignIn();
      }
    } catch (e, stackTrace) {
      AppLogger.e(
        'SPLASH',
        'Failed to initialize user (anonymous sign-in)',
        e,
        stackTrace,
      );
      CrashlyticsService().recordError(
        e,
        stackTrace,
        reason: 'SplashView: Failed to initialize user (anonymous sign-in)',
      );
      if (!mounted) return;

      await _showOfflineDownloads();
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  Future<void> _showOfflineDownloads() async {
    showSnackBar(context, AppLocalizations.of(context)!.offlineMode);
    await _openDownloads(isRoot: true, replace: true);
  }

  /// Toda salida a Descargas pasa por la misma decisión de inicio que la
  /// pantalla principal: botón del aviso y «Abrir la app en el temporizador».
  Future<void> _openDownloads({
    required bool isRoot,
    required bool replace,
  }) async {
    final navigator = Navigator.of(context);
    final route = MaterialPageRoute<void>(
      builder: (context) => DownloadsView(isRoot: isRoot),
    );
    final screen = replace
        ? navigator.pushReplacement(route)
        : navigator.push(route);
    unawaited(StartupTimerRoute.runOnce(navigator));
    await screen;
  }

  Future<void> _initializeServices() async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final clientId = prefs.getString(SharedPreferenceConstants.userId);
      if (clientId != null) {
        await PlaybackAccount.bind(clientId);
      }

      AppLogger.i('SPLASH', 'Starting services initialization');

      // Initialize device info and headers (which now includes user's language preference)
      final deviceInfo = await ref.read(deviceAndAppInfoProvider.future);
      final headerService = HeaderService(deviceInfo);
      await headerService.initialise();
      AppLogger.i('SPLASH', 'Header service initialized');

      // Kick off payment config fetch in the background so it is ready before
      // the donation screen opens. Errors are handled inside the provider.
      if (donationsEnabled && !isCasaTibet) {
        ref.read(paymentConfigProvider.future).ignore();
      }

      // Initialize user data (don't fail if network is unavailable)
      try {
        AppLogger.i('SPLASH', 'Fetching user data...');
        final userData = await ref.refresh(meProvider.future);
        if (userData.id.isNotEmpty) {
          await FirebaseAnalyticsService().setUserId(userData.id);
          await MetaSdkService.instance.setUserId(userData.id);
          unawaited(
            ref.read(pushTokenRegistrarProvider).onSessionReady(userData.id),
          );
        }
      } catch (e, stackTrace) {
        // Check if this is a network error - if so, don't prevent app initialization
        if (e is NetworkConnectionError || e is TimeoutError) {
          AppLogger.w(
            'SPLASH',
            'Network error fetching user data, continuing offline: $e',
          );
        } else {
          AppLogger.e('SPLASH', 'Error fetching user data', e, stackTrace);
          CrashlyticsService().recordError(
            e,
            stackTrace,
            reason:
                'SplashView: Error fetching user data in _initializeServices',
          );
          // For non-network errors, re-throw to prevent app initialization
          rethrow;
        }
      }

      ref.read(rootCombineProvider(context));
      AppLogger.i('SPLASH', 'Services initialization complete');
    } catch (e, stackTrace) {
      AppLogger.e('SPLASH', 'Error initializing services', e, stackTrace);
      CrashlyticsService().recordError(
        e,
        stackTrace,
        reason: 'SplashView: Error initializing services',
      );
      showSnackBar(context, AppLocalizations.of(context)!.appInitError);
      // Re-throw to allow caller to handle offline scenario
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, dynamic result) {
        if (didPop) {
          _checkAuthAndInitialize();
        }
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: _isLoading
            ? Theme.of(context).scaffoldBackgroundColor
            : Colors.transparent,
        body: _isLoading
            ? Center(
                child: SvgPicture.asset(
                  AssetConstants.icLogo,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                  width: 168,
                ),
              )
            : SplashWelcomeLayout(
                showAccountButtons: _showAccountButtons,
                isSigningIn: _isSigningIn,
                onGetStarted: () async {
                  await FirebaseAnalyticsService().logEvent(
                    name: FirebaseAnalyticsService
                        .eventOnboardingSplashscreenContinueTap,
                  );
                  await _handleAnonymousSignIn();
                },
                onSignIn: () async {
                  await FirebaseAnalyticsService().logEvent(
                    name: FirebaseAnalyticsService
                        .eventOnboardingSplashscreenSignupTap,
                  );
                  await Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (context) => const SignUpLogInPage(
                            source: AnalyticsEventConstants.sourceSplash,
                          ),
                        ),
                      )
                      .then((value) {
                        if (value == true) {
                          _checkAuthAndInitialize();
                        }
                      });
                },
              ),
      ),
    );
  }

  // Public method that can be called from outside the class
  Future<void> checkAuthAndInitialize() async {
    return _checkAuthAndInitialize();
  }
}
