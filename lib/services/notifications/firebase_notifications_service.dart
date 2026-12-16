// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/config/brand_firebase_options.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/notifications/push_token_registrar.dart';
import 'package:medito/services/reminders/reminder_launch_action.dart';
import 'package:medito/utils/utils.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/strings/analytics_event_constants.dart';
import '../../models/notification/notification_payload_model.dart';
import '../analytics/firebase_analytics_service.dart';
import '../../routes/routes.dart';
import '../../views/bottom_navigation/bottom_navigation_bar_view.dart';

final firebaseMessagingProvider = Provider<FirebaseMessagingHandler>((ref) {
  return FirebaseMessagingHandler(ref);
});

class FirebaseMessagingHandler {
  final Ref ref;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Track if notifications are initialized
  static bool _isFlutterLocalNotificationsInitialized = false;

  // Create a channel for Android notifications
  static AndroidNotificationChannel? _channel;
  StreamSubscription<String>? _tokenRefreshSub;

  FirebaseMessagingHandler(this.ref);

  /// Verifica `targetAccountHash` contra la sesión activa antes de mostrar o
  /// abrir una notificación privada o de sangha (F05).
  bool isPayloadAllowedForCurrentSession(Map<String, dynamic> data) {
    final prefs = ref.read(sharedPreferencesProvider);
    final meId = ref.read(meProvider).value?.id;
    final currentUserId = (meId != null && meId.isNotEmpty)
        ? meId
        : prefs.getString(SharedPreferenceConstants.serverUserId);
    return PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
      data: data,
      currentUserId: currentUserId,
      brandId: PushTokenRegistrar.storedBrandId(prefs),
      fallbackBrandSlug: brandFileSlug(),
    );
  }

  Future<void> initialize(BuildContext context, WidgetRef ref) async {
    if (isMockMode || !firebaseEnabled) {
      AppLogger.d('FIREBASE_NOTIFICATIONS', 'Firebase Messaging is disabled');
      return;
    }
    try {
      await _setupFlutterNotifications();
      _configureFirebaseMessaging(context, ref);
      _initializeLocalNotifications(context, ref);

      // Enable headless notification presentation for all platforms, but disable badges
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: false, // Never show badges
            sound: true,
          );

      if (kDebugMode) {
        AppLogger.d(
          'FIREBASE_NOTIFICATIONS',
          "Firebase Messaging initialized with foreground presentation enabled (badges disabled)",
        );
      }

      // Request permission explicitly to ensure notifications can show
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: false, // Never request badge permission
        sound: true,
        provisional: false,
      );

      if (kDebugMode) {
        AppLogger.d(
          'FIREBASE_NOTIFICATIONS',
          "Firebase Messaging permission status: ${settings.authorizationStatus}",
        );
      }

      if (Platform.isIOS) {
        await FirebaseMessaging.instance.setAutoInitEnabled(true);
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.d(
          'FIREBASE_NOTIFICATIONS',
          "Error initializing Firebase Messaging: $e",
        );
      }
    }
  }

  Future<void> _setupFlutterNotifications() async {
    if (_isFlutterLocalNotificationsInitialized) {
      return;
    }

    final appName = brandAppName();
    _channel = AndroidNotificationChannel(
      'high_importance_channel', // id
      'Notificaciones de $appName', // title
      description: 'Recibe las novedades de $appName', // description
      importance: Importance.high,
    );

    // Check if the channel already exists (it might have been created in the native code)
    final androidImplementation = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final channelExists =
        await androidImplementation?.areNotificationsEnabled() ?? false;
    if (!channelExists) {
      // Only create the channel if needed
      await androidImplementation?.createNotificationChannel(_channel!);
    }

    _isFlutterLocalNotificationsInitialized = true;
  }

  void _configureFirebaseMessaging(BuildContext context, WidgetRef ref) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    FirebaseMessaging.onMessage.listen(
      (message) => _handleForegroundMessage(message, context, ref),
    );
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _handleMessageOpenedApp(message, context, ref),
    );
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen(
      (newToken) => unawaited(
        ref.read(pushTokenRegistrarProvider).onTokenRefresh(newToken),
      ),
    );
  }

  void _initializeLocalNotifications(BuildContext context, WidgetRef ref) {
    // Match the Firebase example approach
    const initializationSettingsAndroid = AndroidInitializationSettings('logo');

    // For iOS, initialize with proper settings but disable badges.
    // El plugin es uno solo y el último initialize gana: lleva la misma
    // categoría de botones del aviso diario que el proveedor de avisos.
    final initializationSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false, // Never request badge permission
      requestSoundPermission: true,
      notificationCategories: currentReminderCategories(),
    );

    final initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    void onBodyTap(NotificationResponse response) {
      if (ReminderLaunchAction.dispatchDreamYogaResponseIfMatched(response)) {
        return;
      }
      final data = _decodePayload(response.payload);
      if (data != null && !isPayloadAllowedForCurrentSession(data)) {
        return;
      }
      unawaited(_logNotificationOpen(data));

      // Only deep-link when the payload actually asks for one. The daily
      // reminder series carries no type/path, and routing it through
      // _navigate would push a second home view on top of the current
      // screen — the OS opening the app is already the whole intent.
      if (data != null && data['type'] != null) {
        _navigate(context, ref, data);
      }
    }

    // Si el proveedor de avisos inicializa después, su manejador usa este
    // para los toques en el cuerpo del aviso.
    ReminderLaunchAction.bodyTapHandler = onBodyTap;

    _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Los avisos de Yoga de los Sueños y los botones del aviso diario
        // comparten la compuerta unificada de ReminderLaunchAction (DY-17).
        if (ReminderLaunchAction.dispatchDreamYogaResponseIfMatched(response)) {
          return;
        }
        final actionId = response.actionId;
        if (actionId != null && actionId.isNotEmpty) {
          ReminderLaunchAction.handleResponse(response);
          return;
        }
        onBodyTap(response);
      },
    );

    // A reminder fires while the app is terminated, which is the normal case
    // for a 7am notification. That tap never reaches the callback above — it
    // only shows up in the launch details — so without this the taps that
    // matter most were the ones we could not see.
    unawaited(_logColdStartNotificationOpen());

    if (kDebugMode) {
      AppLogger.d('FIREBASE_NOTIFICATIONS', "Local notifications initialized");
    }
  }

  /// Expone el despacho local de [FirebaseMessagingHandler] para verificar
  /// ambos órdenes de inicialización y toques con Firebase activo en pruebas.
  @visibleForTesting
  static void dispatchLocalNotificationResponseForTesting(
    NotificationResponse response, {
    void Function(NotificationResponse response)? onFallbackBodyTap,
  }) {
    if (ReminderLaunchAction.dispatchDreamYogaResponseIfMatched(response)) {
      return;
    }
    final actionId = response.actionId;
    if (actionId != null && actionId.isNotEmpty) {
      ReminderLaunchAction.handleResponse(response);
      return;
    }
    onFallbackBodyTap?.call(response);
  }

  /// Decodes a notification payload without ever throwing. Returns null for a
  /// missing or malformed payload; the open is still logged, as
  /// source='unknown', so a payload regression shows up as a shift in the mix
  /// rather than as silence.
  Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = json.decode(payload);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (e) {
      if (kDebugMode) {
        AppLogger.d(
          'FIREBASE_NOTIFICATIONS',
          'Error decoding notification payload: $e',
        );
      }
      return null;
    }
  }

  Future<void> _logNotificationOpen(
    Map<String, dynamic>? data, {
    String? sourceOverride,
  }) async {
    final source =
        sourceOverride ??
        (data?['source'] as String?) ??
        (data == null ? 'unknown' : AnalyticsEventConstants.sourcePush);
    final day = data?[AnalyticsEventConstants.paramNotificationDay];

    await FirebaseAnalyticsService().logEvent(
      name: AnalyticsEventConstants.notificationOpened,
      parameters: {
        AnalyticsEventConstants.paramSource: source,
        if (day is int) AnalyticsEventConstants.paramNotificationDay: day,
      },
    );
  }

  Future<void> _logColdStartNotificationOpen() async {
    try {
      final details = await _flutterLocalNotificationsPlugin
          .getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp != true) return;

      await _logNotificationOpen(
        _decodePayload(details?.notificationResponse?.payload),
      );
    } catch (e, st) {
      AppLogger.e(
        'FIREBASE_NOTIFICATIONS',
        'Error reading notification launch details: $e',
        st,
      );
    }
  }

  Future<void> _handleForegroundMessage(
    RemoteMessage message,
    BuildContext context,
    WidgetRef ref,
  ) async {
    // Descarta en silencio notificaciones privadas/sangha dirigidas a otra cuenta.
    if (!isPayloadAllowedForCurrentSession(message.data)) {
      AppLogger.d(
        'FIREBASE_NOTIFICATIONS',
        'Dropped push notification due to targetAccountHash mismatch',
      );
      return;
    }

    // Debug log
    if (kDebugMode) {
      AppLogger.d(
        'FIREBASE_NOTIFICATIONS',
        "Received foreground message: ${message.notification?.title ?? message.data['protectedTitle']} / ${message.notification?.body ?? message.data['protectedBody']}",
      );
    }

    // Only show notification manually when the app is in foreground
    // When in background, let the system handle it to avoid duplicates
    if (AppLifecycleState.resumed == WidgetsBinding.instance.lifecycleState) {
      showNotification(message);
    }

    // Still show snackbar for in-app UX, but make sure the context is valid
    if (context.mounted) {
      final localizations = AppLocalizations.of(context)!;
      final bodyText =
          message.notification?.body ??
          message.data['protectedBody']?.toString() ??
          localizations.newMessageFallback;
      final snackBar = SnackBar(
        content: Text(bodyText),
        action: SnackBarAction(
          label: localizations.viewAction,
          onPressed: () {
            if (!isPayloadAllowedForCurrentSession(message.data)) return;
            _navigate(context, ref, message.data);
          },
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }

    await ref.read(reminderProvider).clearBadge();
  }

  void showNotification(RemoteMessage message) {
    if (!isPayloadAllowedForCurrentSession(message.data)) return;

    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;
    final protectedTitle = message.data['protectedTitle']?.toString();
    final protectedBody = message.data['protectedBody']?.toString();
    final isDataOnlyProtected =
        notification == null &&
        ((protectedTitle != null && protectedTitle.isNotEmpty) ||
            (protectedBody != null && protectedBody.isNotEmpty));

    if (_channel != null &&
        !kIsWeb &&
        ((notification != null && android != null) || isDataOnlyProtected)) {
      _flutterLocalNotificationsPlugin.show(
        id: (notification?.hashCode ?? message.messageId.hashCode),
        title: notification?.title ?? protectedTitle,
        body: notification?.body ?? protectedBody,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel!.id,
            _channel!.name,
            channelDescription: _channel!.description,
            icon: 'logo',
            channelShowBadge: false,
          ),
        ),
        payload: json.encode(message.data),
      );
    }
  }

  Future<void> _handleMessageOpenedApp(
    RemoteMessage message,
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!isPayloadAllowedForCurrentSession(message.data)) {
      AppLogger.d(
        'FIREBASE_NOTIFICATIONS',
        'Dropped opened push due to targetAccountHash mismatch',
      );
      return;
    }
    unawaited(
      _logNotificationOpen(
        message.data,
        sourceOverride: AnalyticsEventConstants.sourcePush,
      ),
    );
    _navigate(context, ref, message.data);
    await ref.read(reminderProvider).clearBadge();
  }

  void _navigate(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> data,
  ) {
    var payload = NotificationPayloadModel.fromJson(data);

    if (payload.type?.isNotNullAndNotEmpty() == true) {
      handleNavigation(
        payload.type,
        [payload.id.toString().getIdFromPath(), payload.path],
        context,
        ref: ref,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const BottomNavigationBarView(),
        ),
      );
    }
  }

  Future<void> _clearIOSBadge() async {
    if (Platform.isIOS) {
      // Clear any badge notifications
      const iOSPlatformChannelSpecifics = DarwinNotificationDetails(
        badgeNumber: 0,
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      );

      // This approach ensures the badge is cleared
      await _flutterLocalNotificationsPlugin.show(
        id: 0,
        title: null,
        body: null,
        notificationDetails: const NotificationDetails(
          iOS: iOSPlatformChannelSpecifics,
        ),
      );
    }
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (isMockMode || !firebaseEnabled) return;
  // Inicializa Firebase con las opciones de la marca (para aislados en segundo plano).
  try {
    final initialized = await BrandFirebaseOptions.initializeIfConfigured();
    if (!initialized) return;
  } catch (e) {
    // Firebase might already be initialized
    if (kDebugMode) {
      AppLogger.d(
        'FIREBASE_NOTIFICATIONS',
        'Error initializing Firebase in background handler: $e',
      );
    }
  }

  // We don't need to manually show notifications in the background
  // The system will handle it based on the AndroidManifest.xml configuration
  // This prevents duplicate notifications

  // Verifica targetAccountHash antes de mostrar una notificación data-only
  // en segundo plano; si pertenece a otra cuenta se descarta en silencio.
  try {
    final prefs = await SharedPreferences.getInstance();
    final currentUserId = prefs.getString(
      SharedPreferenceConstants.serverUserId,
    );
    final allowed = PushTokenRegistrar.isPayloadAllowedForCurrentAccount(
      data: message.data,
      currentUserId: currentUserId,
      brandId: PushTokenRegistrar.storedBrandId(prefs),
      fallbackBrandSlug: brandFileSlug(),
    );
    if (!allowed) {
      AppLogger.d(
        'FIREBASE',
        'Dropped background push due to targetAccountHash mismatch',
      );
      return;
    }
    // Para avisos privados data-only ya validados contra la cuenta activa,
    // mostramos una notificación local porque el SO no la muestra sola.
    final protectedTitle = message.data['protectedTitle']?.toString();
    final protectedBody = message.data['protectedBody']?.toString();
    if (message.notification == null &&
        !kIsWeb &&
        ((protectedTitle != null && protectedTitle.isNotEmpty) ||
            (protectedBody != null && protectedBody.isNotEmpty))) {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await plugin.show(
        id: message.messageId.hashCode,
        title: protectedTitle ?? brandAppName(),
        body: protectedBody ?? '',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            '${brandAppName()} Notifications',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@drawable/ic_stat_notify',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: json.encode(message.data),
      );
    }
  } catch (e) {
    AppLogger.w('FIREBASE', 'Could not verify targetAccountHash in background: $e');
    if (message.data.containsKey('targetAccountHash') ||
        message.data['isPrivate']?.toString().toLowerCase() == 'true' ||
        message.data['targetScope']?.toString().toLowerCase() == 'sangha') {
      return;
    }
  }

  // Handle iOS badge count
  if (Platform.isIOS) {
    final container = ProviderContainer();
    final handler = container.read(firebaseMessagingProvider);
    await handler._clearIOSBadge();
  }

  AppLogger.d('FIREBASE', 'Handling a background message ${message.messageId}');
}
