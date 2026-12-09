import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/analytics_event_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/constants/types/type_constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/app_globals.dart' show appReadyCompleter;
import 'package:medito/models/timer/timer_launch.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/routes/routes.dart' as routes show openTimerLaunch;
import 'package:medito/services/shop/fourthwall_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/views/bardo/bardo_list_view.dart';
import 'package:medito/views/donation/contextual_donation_screen.dart';
import 'package:medito/views/journal/practice_journal_screen.dart';
import 'package:medito/views/journeys/journey_detail_screen.dart';
import 'package:medito/views/journeys/journeys_list_screen.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/views/settings/settings_screen.dart';
import 'package:medito/views/subscription/paywall_screen.dart';
import 'package:medito/widgets/snackbar_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Destino reconocido por [classifyBrandDeepLink].
enum BrandDeepLinkKind {
  track,
  pack,
  journey,
  bardo,
  journal,
  policies,
  subscription,
  settings,
  account,
  shop,
  donation,
  url,
  email,
  flow,
  route,
}

/// Resultado puro e inmutable de clasificar un deep link o Universal/App Link.
@immutable
class BrandDeepLinkMatch {
  const BrandDeepLinkMatch({
    required this.kind,
    this.id = '',
    this.subpath = '',
  });

  final BrandDeepLinkKind kind;
  final String id;
  final String subpath;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BrandDeepLinkMatch &&
          other.kind == kind &&
          other.id == id &&
          other.subpath == subpath;

  @override
  int get hashCode => Object.hash(kind, id, subpath);

  @override
  String toString() =>
      'BrandDeepLinkMatch(kind: $kind, id: $id, subpath: $subpath)';
}

List<String>? _extractDeepLinkSegments(Uri uri, {AppBrand? brand}) {
  final targetBrand = brand ?? currentBrand;
  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase();
  final expectedBrandScheme = brandUrlScheme(brand: targetBrand).toLowerCase();
  final expectedBrandHost = brandHostName(brand: targetBrand).toLowerCase();

  final isBrandScheme =
      scheme == expectedBrandScheme || scheme == 'org.meditofoundation';
  final isBrandHttps =
      scheme == 'https' &&
      (host == expectedBrandHost ||
          host == 'www.$expectedBrandHost' ||
          host == 'medito.app');

  final rawSegments = switch ((isBrandScheme, isBrandHttps, host)) {
    (true, _, 'medito') || (_, true, _) => uri.pathSegments,
    (true, _, _) => [uri.host, ...uri.pathSegments],
    _ when scheme == 'https' && host == FourthwallService.shopDomain => [
      TypeConstants.url,
      uri.toString(),
    ],
    _ => null,
  };
  if (rawSegments == null) return null;
  return rawSegments.where((segment) => segment.isNotEmpty).toList();
}

/// Clasifica un URI entrante (Universal Link, App Link o esquema propio) para
/// [brand] (o [currentBrand] si se omite) sin depender de un [Navigator] vivo.
///
/// Devuelve `null` si el dominio/esquema no pertenece a la marca, si solo trae
/// parámetros de campaña (sin ruta) o si la ruta no corresponde a una pantalla.
BrandDeepLinkMatch? classifyBrandDeepLink(Uri uri, {AppBrand? brand}) {
  final segments = _extractDeepLinkSegments(uri, brand: brand);
  if (segments == null || segments.isEmpty) return null;

  final type = segments.first.toLowerCase();
  final id = segments.length > 1 ? segments[1] : '';
  final subpath = segments.length > 2 ? segments.sublist(2).join('/') : '';
  if (type == 'otp' || id.toLowerCase() == 'otp') return null;

  return switch (type) {
    'tracks' || TypeConstants.track when id.isNotEmpty => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.track,
      id: id,
    ),
    'packs' || TypeConstants.pack when id.isNotEmpty => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.pack,
      id: id,
    ),
    'journeys' || 'journey' when id.isNotEmpty => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.journey,
      id: id,
      subpath: subpath,
    ),
    'bardo' => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.bardo,
      id: id,
      subpath: subpath,
    ),
    'journal' => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.journal,
      id: id,
      subpath: subpath,
    ),
    'policies' => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.policies,
      id: id,
      subpath: subpath,
    ),
    'public'
        when id.toLowerCase() == 'policies' ||
            id.toLowerCase() == 'privacy' ||
            id.toLowerCase() == 'terms' =>
      BrandDeepLinkMatch(
        kind: BrandDeepLinkKind.policies,
        id: id.toLowerCase() == 'policies' ? subpath : id.toLowerCase(),
      ),
    'subscription' || 'membership' || 'memberships' => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.subscription,
      id: id,
    ),
    'settings' => const BrandDeepLinkMatch(kind: BrandDeepLinkKind.settings),
    TypeConstants.account || 'signup' => const BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.account,
    ),
    RouteConstants.shop => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.shop,
      id: id,
    ),
    RouteConstants.donation => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.donation,
      id: id,
    ),
    TypeConstants.url || TypeConstants.link
        when Uri.tryParse(id)?.hasScheme == true =>
      BrandDeepLinkMatch(kind: BrandDeepLinkKind.url, id: id),
    TypeConstants.email when id.isNotEmpty => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.email,
      id: id,
    ),
    TypeConstants.flow when id == TypeConstants.downloads => BrandDeepLinkMatch(
      kind: BrandDeepLinkKind.flow,
      id: id,
    ),
    TypeConstants.route => switch (id) {
      TypeConstants.customiseHomeLayout ||
      RouteConstants.analytics ||
      RouteConstants.donation ||
      RouteConstants.shop ||
      RouteConstants.stats ||
      RouteConstants.timer ||
      TypeConstants.account ||
      'signup' => BrandDeepLinkMatch(kind: BrandDeepLinkKind.route, id: id),
      _
          when id.startsWith('${RouteConstants.shop}:') ||
              id.startsWith('${RouteConstants.stats}:') ||
              timerLaunchForRoute(TypeConstants.route, [id]) != null =>
        BrandDeepLinkMatch(kind: BrandDeepLinkKind.route, id: id),
      _ => null,
    },
    _ => null,
  };
}

class DeepLinkService {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  final WidgetRef ref;
  final BuildContext context;
  final AppBrand? brandOverride;

  // Guards against the same URI being delivered twice in quick succession —
  // happens on Android when both `getInitialLink()` and `uriLinkStream` fire
  // for a cold-start intent, or on rapid double-taps of a home-screen widget.
  Uri? _lastHandledUri;
  DateTime? _lastHandledAt;
  // Si ese enlace abre una pantalla: el duplicado responde lo mismo.
  Future<bool> _lastHandledResult = Future.value(false);
  static const _dedupeWindow = Duration(milliseconds: 1500);

  // Completes once the initial link check finishes (hit or miss).
  // SplashView awaits this before applying stored UTM parameters to ensure
  // deferred deep links from Apple Search Ads are stored first.
  static Completer<void> _initialLinkCompleter = Completer<void>();
  static Future<void> get initialLinkProcessed => _initialLinkCompleter.future;

  /// El enlace con que se abrió la app lleva a una pantalla. Solo entonces
  /// gana sobre «Abrir la app en el temporizador»; un enlace que solo trae
  /// datos de campaña (UTM) o que no se reconoce no cuenta.
  static bool hadInitialLink = false;

  /// Vuelve al estado de un arranque nuevo (el completer queda atado a la
  /// zona de la prueba que lo creó).
  @visibleForTesting
  static void resetInitialLinkForTesting() {
    _initialLinkCompleter = Completer<void>();
    hadInitialLink = false;
  }

  DeepLinkService({required this.ref, required this.context, this.brandOverride});

  void initialize() {
    AppLogger.d('DEEPLINK', 'Setting up deep link handlers');

    _checkInitialLink();

    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        handleDeepLink(uri);
      },
      onError: (err) {
        AppLogger.e('DEEPLINK', 'Error from link stream', err);
      },
    );
  }

  Future<void> _checkInitialLink() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        hadInitialLink = await handleDeepLink(initialUri);
      }
    } catch (e) {
      AppLogger.e('DEEPLINK', 'Error checking initial link', e);
    } finally {
      if (!_initialLinkCompleter.isCompleted) {
        _initialLinkCompleter.complete();
      }
    }
  }

  // Espera a que termine la inicialización antes de abrir la pantalla.
  Future<void> _navigateWhenReady(Future<void> Function() navigate) async {
    await _waitUntilAppReady();

    if (!context.mounted) return;

    await navigate();
  }

  static Future<void> _waitUntilAppReady() async {
    try {
      await appReadyCompleter.future.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      AppLogger.w('DEEPLINK', 'App not ready after 15s, proceeding anyway');
    }
  }

  /// Abre el temporizador desde fuera de un enlace (botón de un aviso). Espera
  /// a la app igual que los enlaces y solo abre `TimerView`; la pantalla
  /// revisa si ya hay una sesión antes de empezar. Nunca reproduce aquí.
  static Future<void> openTimerLaunch(
    TimerLaunch launch, {
    required String source,
  }) async {
    await _waitUntilAppReady();
    await routes.openTimerLaunch(launch, source: source);
  }

  void dispose() {
    _linkSubscription?.cancel();
  }

  /// Devuelve true solo si el enlace abre una pantalla.
  Future<bool> handleDeepLink(Uri uri) async {
    final now = DateTime.now();
    if (_lastHandledUri == uri &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < _dedupeWindow) {
      AppLogger.d(
        'DEEPLINK',
        'Ignoring duplicate deep link within dedupe window',
      );
      return _lastHandledResult;
    }
    _lastHandledUri = uri;
    _lastHandledAt = now;
    return _lastHandledResult = _handleNewDeepLink(uri);
  }

  Future<bool> _handleNewDeepLink(Uri uri) async {
    try {
      // Detect home-screen widget taps via the `source` query param so we can
      // attribute opens. Both iOS and Android widgets append
      // `?source=home_widget&widget=<type>` to their tap URIs.
      _logIfHomeWidgetTap(uri);

      // Extract and store UTM parameters before navigation
      await _storeUtmParameters(uri);

      final navigate = _resolveNavigation(uri);
      if (navigate == null) return false;
      unawaited(_navigateWhenReady(navigate));
      return true;
    } catch (e) {
      AppLogger.e('DEEPLINK', 'Error handling deep link', e);
      if (context.mounted) {
        final localizations = AppLocalizations.of(context);
        if (localizations != null) {
          showSnackBar(context, localizations.deepLinkError);
        }
      }
      return false;
    }
  }

  // La decisión de arranque usa la misma acción que se ejecuta al navegar.
  Future<void> Function()? _resolveNavigation(Uri uri) {
    final timerLaunch = TimerLaunch.fromUri(uri);
    if (timerLaunch != null) return () => routes.openTimerLaunch(timerLaunch);

    final segments = _extractDeepLinkSegments(uri, brand: brandOverride);
    if (segments == null) {
      if (context.mounted) {
        final l10n = AppLocalizations.of(context);
        if (l10n != null) showSnackBar(context, l10n.invalidDeepLink);
      }
      return null;
    }

    final match = classifyBrandDeepLink(uri, brand: brandOverride);
    if (match == null) return null;

    if (match.kind == BrandDeepLinkKind.bardo &&
        appReadyCompleter.isCompleted &&
        !ref.read(featuresProvider).bardo) {
      AppLogger.d(
        'DEEPLINK',
        'Ignoring bardo deep link because bardo feature flag is disabled',
      );
      return null;
    }

    return switch (match.kind) {
      BrandDeepLinkKind.bardo => () async {
        if (!ref.read(featuresProvider).bardo) {
          AppLogger.d(
            'DEEPLINK',
            'Skipping bardo navigation because bardo feature flag is disabled',
          );
          return;
        }
        await navigatorKey.currentState?.push<void>(
          MaterialPageRoute(builder: (_) => const BardoListView()),
        );
      },
      BrandDeepLinkKind.journey => () async {
        final destination = match.id.trim().isEmpty
            ? const JourneysListScreen()
            : JourneyDetailScreen(journeyId: match.id.trim());
        await navigatorKey.currentState?.push<void>(
          MaterialPageRoute(builder: (_) => destination),
        );
      },
      BrandDeepLinkKind.journal => () async {
        await navigatorKey.currentState?.push<void>(
          MaterialPageRoute(builder: (_) => const PracticeJournalScreen()),
        );
      },
      BrandDeepLinkKind.policies => () async {
        final initialTab = match.id.toLowerCase().contains('term')
            ? PolicyTab.terms
            : PolicyTab.privacy;
        await navigatorKey.currentState?.push<void>(
          MaterialPageRoute(
            builder: (_) => PolicyViewerScreen(initialTab: initialTab),
          ),
        );
      },
      BrandDeepLinkKind.subscription => () async {
        if (!isCasaTibet) {
          await navigatorKey.currentState?.push<void>(
            MaterialPageRoute(builder: (_) => const PaywallScreen()),
          );
          return;
        }
        final features = ref.read(featuresProvider);
        final destination =
            (donationsEnabled || features.donationUri != null)
                ? ContextualDonationScreen(donationUri: features.donationUri)
                : const SettingsScreen();
        await navigatorKey.currentState?.push<void>(
          MaterialPageRoute(builder: (_) => destination),
        );
      },
      BrandDeepLinkKind.track => () => handleNavigation(
        TypeConstants.track,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.pack => () => handleNavigation(
        TypeConstants.pack,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.settings => () => handleNavigation(
        'settings',
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.account => () => handleNavigation(
        TypeConstants.account,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.shop => () => handleNavigation(
        RouteConstants.shop,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.donation => () => handleNavigation(
        RouteConstants.donation,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.url => () => handleNavigation(
        TypeConstants.url,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.email => () => handleNavigation(
        TypeConstants.email,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.flow => () => handleNavigation(
        TypeConstants.flow,
        [match.id],
        context,
        ref: ref,
      ),
      BrandDeepLinkKind.route => () => handleNavigation(
        TypeConstants.route,
        [match.id],
        context,
        ref: ref,
      ),
    };
  }

  void _logIfHomeWidgetTap(Uri uri) {
    try {
      final source = uri.queryParameters['source'];
      if (source != AnalyticsEventConstants.widgetDeepLinkSource) return;

      final widgetType = uri.queryParameters['widget'] ?? 'unknown';
      final params = <String, Object>{
        AnalyticsEventConstants.paramWidgetType: widgetType,
        'platform': Platform.isIOS ? 'ios' : 'android',
      };

      // Include the track id when present so we can correlate widget taps
      // with content (Up Next widget only). Normalise across the two URI
      // forms used by the widgets:
      //   Android: <brandUrlScheme>://medito/tracks/{id}?…
      //   iOS:     <brandUrlScheme>://tracks/{id}?…
      final normalised = uri.host == 'medito'
          ? uri.pathSegments
          : <String>[uri.host, ...uri.pathSegments];
      final tracksIdx = normalised.indexOf('tracks');
      if (tracksIdx != -1 && tracksIdx + 1 < normalised.length) {
        params[AnalyticsEventConstants.paramSessionId] =
            normalised[tracksIdx + 1];
      }

      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logEvent(
              name: AnalyticsEventConstants.homeWidgetTapped,
              parameters: params,
            ),
      );
      AppLogger.d('DEEPLINK', 'Home widget tap logged: $widgetType');
    } catch (e) {
      AppLogger.w('DEEPLINK', 'Failed to log home widget tap: $e');
    }
  }

  Future<void> _storeUtmParameters(Uri uri) async {
    try {
      final queryParameters = uri.queryParameters;

      if (queryParameters.isEmpty) {
        AppLogger.d('DEEPLINK', 'No query parameters found in deep link');
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      var storedCount = 0;

      final utmParams = [
        SharedPreferenceConstants.utmSource,
        SharedPreferenceConstants.utmMedium,
        SharedPreferenceConstants.utmCampaign,
        SharedPreferenceConstants.utmTerm,
        SharedPreferenceConstants.utmContent,
      ];

      for (final paramKey in utmParams) {
        final value = queryParameters[paramKey];
        if (value != null && value.isNotEmpty) {
          await prefs.setString(paramKey, value);
          storedCount++;
        }
      }

      if (storedCount > 0) {
        AppLogger.d(
          'DEEPLINK',
          'Stored $storedCount UTM parameter(s) for later application',
        );
      } else {
        AppLogger.d('DEEPLINK', 'No UTM parameters found in query string');
      }
    } catch (e) {
      AppLogger.e('DEEPLINK', 'Error storing UTM parameters', e);
    }
  }
}
