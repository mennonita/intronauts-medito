import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

const int kDreamYogaNotificationMinId = 7400;
const int kDreamYogaNotificationMaxId = 7499;
const int kDreamYogaDaytimeBaseId = 7400;
const int kDreamYogaDaytimeDays = 3;
const int kDreamYogaDaytimeMaxPerDay = 8;
const int kDreamYogaMorningNotificationId = 7430;
const int kDreamYogaEveningNotificationId = 7431;
const int kDreamYogaWbtbNotificationId = 7432;

const String kDreamYogaNotificationSource = 'dream_yoga';
const String kDreamYogaAndroidChannelId = 'intronauts_dream_yoga_channel';
const String kDreamYogaAndroidChannelName = 'Yoga de los Sueños';
const String kDreamYogaAndroidChannelDescription =
    'Recordatorios locales de práctica diurna, diario y ritual nocturno';

enum DreamYogaNotificationKind {
  daytime('daytime'),
  morning('morning'),
  evening('evening'),
  wbtb('wbtb');

  const DreamYogaNotificationKind(this.wire);
  final String wire;

  static DreamYogaNotificationKind? tryFromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return null;
  }
}

/// Carga útil JSON firmada con marca, cuenta, fecha de práctica y expiración UTC.
@immutable
class DreamYogaNotificationPayload extends Equatable {
  const DreamYogaNotificationPayload({
    required this.kind,
    required this.accountId,
    required this.brand,
    required this.practiceDate,
    required this.expiresAt,
  });

  final DreamYogaNotificationKind kind;
  final String accountId;
  final String brand;
  final String practiceDate;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => {
    'source': kDreamYogaNotificationSource,
    'kind': kind.wire,
    'accountId': accountId,
    'brand': brand,
    'practiceDate': practiceDate,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };

  String encode() => jsonEncode(toJson());

  static DreamYogaNotificationPayload? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return tryParseMap(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  static DreamYogaNotificationPayload? tryParseMap(Map<String, dynamic> map) {
    if (map['source']?.toString() != kDreamYogaNotificationSource) return null;
    final kind = DreamYogaNotificationKind.tryFromWire(map['kind']);
    final accountId = map['accountId']?.toString().trim() ?? '';
    final brand = map['brand']?.toString().trim() ?? '';
    final practiceDate = map['practiceDate']?.toString().trim() ?? '';
    final expiresAt = DateTime.tryParse(map['expiresAt']?.toString() ?? '');
    if (kind == null ||
        accountId.isEmpty ||
        brand.isEmpty ||
        practiceDate.isEmpty ||
        expiresAt == null) {
      return null;
    }
    return DreamYogaNotificationPayload(
      kind: kind,
      accountId: accountId,
      brand: brand,
      practiceDate: practiceDate,
      expiresAt: expiresAt.toUtc(),
    );
  }

  @override
  List<Object?> get props => [kind, accountId, brand, practiceDate, expiresAt];
}

/// Adaptador inyectable de avisos locales. La implementación por defecto reutiliza
/// [ReminderProvider.ensurePluginInitialized] y [ReminderProvider.sharedPlugin],
/// sin llamar nunca a `plugin.initialize(...)` por separado.
abstract interface class DreamYogaNotificationsAdapter {
  Future<void> ensureInitialized();

  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    required String payload,
    DateTimeComponents? matchDateTimeComponents,
  });

  Future<void> cancel({required int id});
}

class SharedPluginDreamYogaNotificationsAdapter
    implements DreamYogaNotificationsAdapter {
  const SharedPluginDreamYogaNotificationsAdapter();

  @override
  Future<void> ensureInitialized() => ReminderProvider.ensurePluginInitialized();

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    required String payload,
    DateTimeComponents? matchDateTimeComponents,
  }) {
    return ReminderProvider.sharedPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: androidScheduleMode,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  @override
  Future<void> cancel({required int id}) =>
      ReminderProvider.sharedPlugin.cancel(id: id);
}

class DreamYogaNotificationsService {
  DreamYogaNotificationsService({
    DreamYogaNotificationsAdapter? adapter,
    DateTime Function()? now,
    SharedPreferences? prefs,
    this.syncDebounce = const Duration(seconds: 60),
  }) : _adapter = adapter ?? const SharedPluginDreamYogaNotificationsAdapter(),
       _now = now ?? DateTime.now,
       _prefs = prefs;

  static const Duration wbtbExpiryWindow = Duration(hours: 4);
  static const Duration standardExpiryWindow = Duration(hours: 12);

  final DreamYogaNotificationsAdapter _adapter;
  final DateTime Function() _now;
  final SharedPreferences? _prefs;
  final Duration syncDebounce;

  DateTime? _lastSyncAtUtc;

  static List<int> get daytimeSlotIds => List<int>.generate(
    kDreamYogaDaytimeDays * kDreamYogaDaytimeMaxPerDay,
    (index) => kDreamYogaDaytimeBaseId + index,
    growable: false,
  );

  static List<int> get allNotificationIds => [
    ...daytimeSlotIds,
    kDreamYogaMorningNotificationId,
    kDreamYogaEveningNotificationId,
    kDreamYogaWbtbNotificationId,
  ];

  NotificationDetails _details({bool highImportance = false}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        kDreamYogaAndroidChannelId,
        kDreamYogaAndroidChannelName,
        channelDescription: kDreamYogaAndroidChannelDescription,
        icon: androidNotificationIcon,
        importance: highImportance
            ? Importance.high
            : Importance.defaultImportance,
        priority: highImportance ? Priority.high : Priority.defaultPriority,
        playSound: true,
      ),
      iOS: const DarwinNotificationDetails(presentSound: true),
    );
  }

  tz.Location _resolveLocation(String timezoneName) {
    try {
      return tz.getLocation(timezoneName.trim());
    } catch (_) {
      return tz.local;
    }
  }

  static String formatIsoDate(tz.TZDateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static (int, int)? _parseHhMm(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(raw.trim());
    if (match == null) return null;
    return (int.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  /// Renueva la ventana deslizante de 3 días (`7400..7423`), el aviso matutino
  /// (`7430`) y el aviso nocturno (`7431`). Respeta un debounce de 60 s en
  /// lanzamientos/reanudaciones salvo cuando `force == true`.
  Future<bool> syncSlidingWindow({
    required DreamYogaConfig config,
    required DreamYogaUserSettings settings,
    required String accountId,
    required String brand,
    bool force = false,
  }) async {
    final normalizedAccount = accountId.trim();
    final normalizedBrand = brand.trim();
    if (normalizedAccount.isEmpty || normalizedBrand.isEmpty) {
      return false;
    }

    final nowUtc = _now().toUtc();
    if (!force) {
      final lastMs = _prefs?.getInt(
        SharedPreferenceConstants.dreamYogaLastWindowSyncMs,
      );
      final lastSync =
          _lastSyncAtUtc ??
          (lastMs != null
              ? DateTime.fromMillisecondsSinceEpoch(lastMs, isUtc: true)
              : null);
      if (lastSync != null && nowUtc.difference(lastSync) < syncDebounce) {
        return false;
      }
    }

    await _adapter.ensureInitialized();

    // Limpia la ventana diurna y recordatorios diarios antes de reprogramar.
    for (final id in daytimeSlotIds) {
      await _adapter.cancel(id: id);
    }
    await _adapter.cancel(id: kDreamYogaMorningNotificationId);
    await _adapter.cancel(id: kDreamYogaEveningNotificationId);

    // Si WBTB dejó de estar autorizado, se cancela 7432 de inmediato.
    if (!config.wbtbEnabled ||
        !settings.wbtbOptIn ||
        settings.wbtbSafetyAcknowledgedAt == null) {
      await _adapter.cancel(id: kDreamYogaWbtbNotificationId);
    }

    final location = _resolveLocation(settings.timezone);
    final nowLocal = tz.TZDateTime.from(nowUtc, location);

    // 1) Señales diurnas rotando `config.daytimePrompts` en 3 días (`7400..7423`).
    if (settings.daytimeCuesEnabled &&
        config.daytimePrompts.isNotEmpty &&
        settings.daytimeWindowEndHour > settings.daytimeWindowStartHour) {
      final perDay = settings.daytimeCuesPerDay.clamp(
        1,
        kDreamYogaDaytimeMaxPerDay,
      );
      final totalMinutes =
          (settings.daytimeWindowEndHour - settings.daytimeWindowStartHour) *
          60;
      final stepMinutes = totalMinutes / (perDay + 1);
      final prompts = config.daytimePrompts;

      for (var dayOffset = 0; dayOffset < kDreamYogaDaytimeDays; dayOffset++) {
        for (var slot = 0; slot < perDay; slot++) {
          final minutesFromStart = (stepMinutes * (slot + 1)).round();
          final hour = settings.daytimeWindowStartHour + minutesFromStart ~/ 60;
          final minute = minutesFromStart % 60;
          final fireLocal = tz.TZDateTime(
            location,
            nowLocal.year,
            nowLocal.month,
            nowLocal.day + dayOffset,
            hour,
            minute,
          );
          if (!fireLocal.isAfter(nowLocal)) continue;

          final id =
              kDreamYogaDaytimeBaseId +
              dayOffset * kDreamYogaDaytimeMaxPerDay +
              slot;
          final prompt = prompts[(dayOffset * perDay + slot) % prompts.length];
          final payload = DreamYogaNotificationPayload(
            kind: DreamYogaNotificationKind.daytime,
            accountId: normalizedAccount,
            brand: normalizedBrand,
            practiceDate: formatIsoDate(fireLocal),
            expiresAt: fireLocal.toUtc().add(standardExpiryWindow),
          );

          await _adapter.zonedSchedule(
            id: id,
            title: 'Yoga de los Sueños',
            body: prompt.text,
            scheduledDate: fireLocal,
            notificationDetails: _details(),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payload.encode(),
          );
        }
      }
    }

    // 2) Recordatorio matutino de captura (`7430`).
    final morningTime = _parseHhMm(settings.morningReminderTime);
    if (morningTime != null) {
      final fireLocal = _nextLocalOccurrence(
        nowLocal,
        morningTime.$1,
        morningTime.$2,
      );
      final payload = DreamYogaNotificationPayload(
        kind: DreamYogaNotificationKind.morning,
        accountId: normalizedAccount,
        brand: normalizedBrand,
        practiceDate: formatIsoDate(fireLocal),
        expiresAt: fireLocal.toUtc().add(standardExpiryWindow),
      );
      await _adapter.zonedSchedule(
        id: kDreamYogaMorningNotificationId,
        title: 'Registra tu sueño',
        body: 'Anota tus recuerdos al despertar antes de que se desvanezcan.',
        scheduledDate: fireLocal,
        notificationDetails: _details(highImportance: true),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload.encode(),
      );
    }

    // 3) Recordatorio nocturno de ritual (`7431`).
    final eveningTime = _parseHhMm(settings.nightReminderTime);
    if (eveningTime != null) {
      final fireLocal = _nextLocalOccurrence(
        nowLocal,
        eveningTime.$1,
        eveningTime.$2,
      );
      final payload = DreamYogaNotificationPayload(
        kind: DreamYogaNotificationKind.evening,
        accountId: normalizedAccount,
        brand: normalizedBrand,
        practiceDate: formatIsoDate(fireLocal),
        expiresAt: fireLocal.toUtc().add(standardExpiryWindow),
      );
      await _adapter.zonedSchedule(
        id: kDreamYogaEveningNotificationId,
        title: 'Ritual nocturno',
        body: 'Prepara tu postura, intención lúcida y descanso consciente.',
        scheduledDate: fireLocal,
        notificationDetails: _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload.encode(),
      );
    }

    _lastSyncAtUtc = nowUtc;
    await _prefs?.setInt(
      SharedPreferenceConstants.dreamYogaLastWindowSyncMs,
      nowUtc.millisecondsSinceEpoch,
    );
    return true;
  }

  /// Programa el recordatorio local de UNA SOLA NOCHE para WBTB (`7432`).
  /// Nunca es recurrente y lleva `expiresAt = scheduledFireAt + 4h`.
  Future<bool> scheduleTonightWbtb({
    required DreamYogaConfig config,
    required DreamYogaUserSettings settings,
    required DreamYogaNightSession nightSession,
    required String accountId,
    required String brand,
    required String practiceDate,
  }) async {
    final normalizedAccount = accountId.trim();
    final normalizedBrand = brand.trim();
    final normalizedDate = practiceDate.trim();
    if (normalizedAccount.isEmpty ||
        normalizedBrand.isEmpty ||
        normalizedDate.isEmpty ||
        !config.wbtbEnabled ||
        !settings.wbtbOptIn ||
        settings.wbtbSafetyAcknowledgedAt == null ||
        !nightSession.wbtbPlanned) {
      await cancelWbtb();
      return false;
    }

    await _adapter.ensureInitialized();
    await _adapter.cancel(id: kDreamYogaWbtbNotificationId);

    final delayMinutes = settings.wbtbDelayMinutes.clamp(270, 390);
    final fireUtc = _now().toUtc().add(Duration(minutes: delayMinutes));
    final location = _resolveLocation(settings.timezone);
    final fireLocal = tz.TZDateTime.from(fireUtc, location);

    final payload = DreamYogaNotificationPayload(
      kind: DreamYogaNotificationKind.wbtb,
      accountId: normalizedAccount,
      brand: normalizedBrand,
      practiceDate: normalizedDate,
      expiresAt: fireUtc.add(wbtbExpiryWindow),
    );

    await _adapter.zonedSchedule(
      id: kDreamYogaWbtbNotificationId,
      title: 'Despertar consciente (WBTB)',
      body: 'Regresa suavemente a tu intención lúcida antes de volver a dormir.',
      scheduledDate: fireLocal,
      notificationDetails: _details(highImportance: true),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload.encode(),
    );
    return true;
  }

  Future<void> cancelWbtb() async {
    try {
      await _adapter.ensureInitialized();
      await _adapter.cancel(id: kDreamYogaWbtbNotificationId);
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Could not cancel WBTB notification: $e');
    }
  }

  Future<void> cancelAll() async {
    _lastSyncAtUtc = null;
    await _prefs?.remove(SharedPreferenceConstants.dreamYogaLastWindowSyncMs);
    try {
      await _adapter.ensureInitialized();
      for (final id in allNotificationIds) {
        await _adapter.cancel(id: id);
      }
    } catch (e) {
      AppLogger.w(
        'DREAM_YOGA',
        'Could not cancel Dream Yoga notifications: $e',
      );
    }
  }

  static tz.TZDateTime _nextLocalOccurrence(
    tz.TZDateTime nowLocal,
    int hour,
    int minute,
  ) {
    final today = tz.TZDateTime(
      nowLocal.location,
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      hour,
      minute,
    );
    if (today.isAfter(nowLocal)) return today;
    return tz.TZDateTime(
      nowLocal.location,
      nowLocal.year,
      nowLocal.month,
      nowLocal.day + 1,
      hour,
      minute,
    );
  }
}
