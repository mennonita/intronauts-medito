import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand_firebase_options.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrato mínimo de red para registrar y revocar tokens push.
abstract class PushTokenApiClient {
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
  });

  Future<void> revokeTokenAuthenticated({required String token});

  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  });
}

class HttpPushTokenApiClient implements PushTokenApiClient {
  HttpPushTokenApiClient(this._http);

  final HttpApiService _http;

  static const _tokensPath = 'push/tokens';
  static const _revokePath = 'push/tokens/revoke';

  @override
  Future<Map<String, dynamic>> registerToken({
    required String token,
    required String platform,
    required String tokenType,
    String? appVersion,
  }) {
    return _http.postRequest(
      _tokensPath,
      body: {
        'token': token,
        'platform': platform,
        'tokenType': tokenType,
        if (appVersion != null && appVersion.trim().isNotEmpty)
          'appVersion': appVersion.trim(),
      },
    );
  }

  @override
  Future<void> revokeTokenAuthenticated({required String token}) async {
    await _http.deleteRequest(_tokensPath, body: {'token': token});
  }

  @override
  Future<void> revokeTokenWithSecret({
    required String token,
    required String revocationSecret,
  }) async {
    await _http.postRequest(
      _revokePath,
      body: {'token': token, 'revocationSecret': revocationSecret},
    );
  }
}

/// Administra el ciclo de vida completo de los tokens push del dispositivo (F05):
/// 1. Al arrancar, vacía cualquier revocación pendiente (`pending_push_token_revoke`).
/// 2. Al quedar lista la sesión, registra el token FCM con `tokenType: 'fcm'` y
///    persiste el `revocationSecret` devuelto por el servidor.
/// 3. Cuando Firebase rota el token (`onTokenRefresh`), revoca el anterior y
///    registra el nuevo.
/// 4. Al cerrar sesión o eliminar la cuenta, intenta revocar en línea; si está
///    sin conexión o falla, guarda `{ token, revocationSecret }` en
///    `pending_push_token_revoke` para revocarlo en el siguiente arranque en línea
///    ANTES de que otra cuenta inicie sesión.
class PushTokenRegistrar {
  PushTokenRegistrar({
    required PushTokenApiClient apiClient,
    required SharedPreferences prefs,
    Future<String?> Function()? getFcmToken,
    String Function()? getPlatform,
    Future<String?> Function()? getAppVersion,
    bool Function()? isPushEnabled,
  }) : _api = apiClient,
       _prefs = prefs,
       _getFcmToken = getFcmToken ?? _defaultGetFcmToken,
       _getPlatform = getPlatform ?? _defaultGetPlatform,
       _getAppVersion = getAppVersion ?? _defaultGetAppVersion,
       _isPushEnabled = isPushEnabled ?? _defaultIsPushEnabled;

  final PushTokenApiClient _api;
  final SharedPreferences _prefs;
  final Future<String?> Function() _getFcmToken;
  final String Function() _getPlatform;
  final Future<String?> Function() _getAppVersion;
  final bool Function() _isPushEnabled;

  @visibleForTesting
  static const registeredTokenKey = 'push_registered_token';
  @visibleForTesting
  static const revocationSecretKey = 'push_revocation_secret';
  @visibleForTesting
  static const registeredUserIdKey = 'push_registered_user_id';
  @visibleForTesting
  static const registeredBrandIdKey = 'push_registered_brand_id';
  @visibleForTesting
  static const pendingRevokeKey = 'pending_push_token_revoke';

  static Future<String?> _defaultGetFcmToken() async {
    if (!_defaultIsPushEnabled()) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      AppLogger.w('PUSH', 'No se pudo obtener el token FCM: $e');
      return null;
    }
  }

  static String _defaultGetPlatform() {
    if (!kIsWeb && Platform.isIOS) return 'ios';
    return 'android';
  }

  static Future<String?> _defaultGetAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return null;
    }
  }

  static bool _defaultIsPushEnabled() =>
      !isMockMode && firebaseEnabled && BrandFirebaseOptions.isInitialized;

  /// Identificador de marca guardado tras el último registro de token push.
  static String? storedBrandId(SharedPreferences prefs) {
    final value = prefs.getString(registeredBrandIdKey)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Calcula el hash determinista `sha256('<brandId>:<userId>')` en minúsculas
  /// para verificar notificaciones privadas o de sangha (F05).
  static String computeTargetAccountHash({
    required String brandId,
    required String userId,
  }) {
    return sha256.convert(utf8.encode('$brandId:$userId')).toString();
  }

  /// Verifica si una notificación push corresponde a la cuenta activa.
  ///
  /// - Si trae `targetAccountHash`: exige coincidencia exacta con
  ///   `sha256('<brandId>:<currentUserId>')`. Si no coincide o no hay usuario
  ///   activo, se descarta en silencio.
  /// - Si no trae `targetAccountHash` pero viene marcada como privada
  ///   (`isPrivate == 'true'`) o de sangha (`targetScope == 'sangha'`), se
  ///   descarta por seguridad (fail-closed).
  /// - Si es una notificación pública normal, se permite.
  static bool isPayloadAllowedForCurrentAccount({
    required Map<String, dynamic> data,
    required String? currentUserId,
    required String? brandId,
    String? fallbackBrandSlug,
  }) {
    final rawTargetHash = data['targetAccountHash']?.toString().trim() ?? '';
    final isPrivate =
        data['isPrivate']?.toString().trim().toLowerCase() == 'true';
    final isSanghaScoped =
        data['targetScope']?.toString().trim().toLowerCase() == 'sangha';

    if (rawTargetHash.isEmpty) {
      return !(isPrivate || isSanghaScoped);
    }

    final userId = currentUserId?.trim() ?? '';
    if (userId.isEmpty) return false;

    final expected = rawTargetHash.toLowerCase();
    final primaryBrand = brandId?.trim() ?? '';
    if (primaryBrand.isNotEmpty) {
      return computeTargetAccountHash(brandId: primaryBrand, userId: userId) ==
          expected;
    }
    final fallbackBrand = fallbackBrandSlug?.trim() ?? '';
    if (fallbackBrand.isNotEmpty) {
      return computeTargetAccountHash(brandId: fallbackBrand, userId: userId) ==
          expected;
    }
    return false;
  }

  /// Vacía cualquier revocación pendiente guardada durante un cierre sin conexión.
  /// Regresa `true` si no había pendiente o si se revocó correctamente.
  Future<bool> flushPendingRevoke() async {
    final raw = _prefs.getString(pendingRevokeKey);
    if (raw == null || raw.isEmpty) return true;

    Map<String, dynamic>? decoded;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map<String, dynamic>) {
        decoded = parsed;
      }
    } catch (_) {
      await _prefs.remove(pendingRevokeKey);
      return true;
    }

    final token = decoded?['token']?.toString().trim() ?? '';
    final secret = decoded?['revocationSecret']?.toString().trim() ?? '';
    if (token.isEmpty || secret.isEmpty) {
      await _prefs.remove(pendingRevokeKey);
      return true;
    }

    try {
      await _api.revokeTokenWithSecret(token: token, revocationSecret: secret);
      await _prefs.remove(pendingRevokeKey);
      return true;
    } on NotFoundError {
      // El token ya no existe o ya había sido revocado.
      await _prefs.remove(pendingRevokeKey);
      return true;
    } catch (e) {
      AppLogger.w(
        'PUSH',
        'No se pudo vaciar la revocación pendiente del token push: $e',
      );
      return false;
    }
  }

  /// Ejecuta el ciclo de inicio de sesión: primero vacía revocaciones pendientes,
  /// revoca cualquier token previo de otra cuenta en este dispositivo y luego
  /// registra el token FCM vigente para [userId].
  Future<void> onSessionReady(String userId) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) return;

    await flushPendingRevoke();

    final previousUserId = _prefs.getString(registeredUserIdKey)?.trim();
    final previousToken = _prefs.getString(registeredTokenKey)?.trim();
    final previousSecret = _prefs.getString(revocationSecretKey)?.trim();
    if (previousUserId != null &&
        previousUserId.isNotEmpty &&
        previousUserId != trimmedUserId &&
        previousToken != null &&
        previousToken.isNotEmpty) {
      await _revokePreviousAccountToken(
        token: previousToken,
        revocationSecret: previousSecret,
      );
    }

    if (!_isPushEnabled()) return;

    final token = (await _getFcmToken())?.trim();
    if (token == null || token.isEmpty) return;

    await _registerToken(token: token, userId: trimmedUserId);
  }

  /// Rota el token cuando Firebase emite uno nuevo.
  Future<void> onTokenRefresh(String newToken, {String? userId}) async {
    final trimmedNew = newToken.trim();
    if (trimmedNew.isEmpty) return;

    await flushPendingRevoke();

    final oldToken = _prefs.getString(registeredTokenKey)?.trim();
    final oldSecret = _prefs.getString(revocationSecretKey)?.trim();
    final effectiveUserId =
        (userId ?? _prefs.getString(registeredUserIdKey))?.trim() ?? '';

    if (oldToken != null && oldToken.isNotEmpty && oldToken != trimmedNew) {
      await _revokeOldTokenOnRefresh(
        oldToken: oldToken,
        oldSecret: oldSecret,
      );
    }

    if (!_isPushEnabled()) return;
    await _registerToken(token: trimmedNew, userId: effectiveUserId);
  }

  /// Revoca el token actual al cerrar sesión o eliminar la cuenta.
  /// Si la red falla, guarda `{ token, revocationSecret }` en
  /// `pending_push_token_revoke` para revocarlo en el siguiente arranque en línea.
  Future<void> onSignOutOrDelete() async {
    final token = _prefs.getString(registeredTokenKey)?.trim();
    final secret = _prefs.getString(revocationSecretKey)?.trim();

    if (token == null || token.isEmpty) {
      await _clearActiveTokenPrefs();
      return;
    }

    try {
      await _api.revokeTokenAuthenticated(token: token);
      await _prefs.remove(pendingRevokeKey);
    } catch (e) {
      AppLogger.w(
        'PUSH',
        'No se pudo revocar el token push al cerrar sesión; se encola para el próximo arranque: $e',
      );
      if (secret != null && secret.isNotEmpty) {
        await _persistPendingRevoke(token: token, revocationSecret: secret);
      }
    } finally {
      await _clearActiveTokenPrefs();
    }
  }

  Future<void> _registerToken({
    required String token,
    required String userId,
  }) async {
    try {
      final appVersion = await _getAppVersion();
      final response = await _api.registerToken(
        token: token,
        platform: _getPlatform(),
        tokenType: 'fcm',
        appVersion: appVersion,
      );
      final revocationSecret = response['revocationSecret']?.toString().trim();
      final tokenObj = response['token'];
      final brandIdFromToken = tokenObj is Map<String, dynamic>
          ? tokenObj['brandId']?.toString().trim()
          : null;
      final brandId =
          brandIdFromToken ?? response['brandId']?.toString().trim();

      await _prefs.setString(registeredTokenKey, token);
      if (revocationSecret != null && revocationSecret.isNotEmpty) {
        await _prefs.setString(revocationSecretKey, revocationSecret);
      }
      if (userId.isNotEmpty) {
        await _prefs.setString(registeredUserIdKey, userId);
      }
      if (brandId != null && brandId.isNotEmpty) {
        await _prefs.setString(registeredBrandIdKey, brandId);
      }
    } catch (e) {
      AppLogger.w('PUSH', 'No se pudo registrar el token push: $e');
    }
  }

  Future<void> _revokePreviousAccountToken({
    required String token,
    String? revocationSecret,
  }) async {
    if (revocationSecret != null && revocationSecret.isNotEmpty) {
      try {
        await _api.revokeTokenWithSecret(
          token: token,
          revocationSecret: revocationSecret,
        );
      } catch (e) {
        AppLogger.w(
          'PUSH',
          'No se pudo revocar el token de la cuenta anterior; se encola: $e',
        );
        await _persistPendingRevoke(
          token: token,
          revocationSecret: revocationSecret,
        );
      }
    }
    await _clearActiveTokenPrefs();
  }

  Future<void> _revokeOldTokenOnRefresh({
    required String oldToken,
    String? oldSecret,
  }) async {
    try {
      if (oldSecret != null && oldSecret.isNotEmpty) {
        await _api.revokeTokenWithSecret(
          token: oldToken,
          revocationSecret: oldSecret,
        );
      } else {
        await _api.revokeTokenAuthenticated(token: oldToken);
      }
    } catch (e) {
      AppLogger.w(
        'PUSH',
        'No se pudo revocar el token anterior al rotar; se encola si hay secreto: $e',
      );
      if (oldSecret != null && oldSecret.isNotEmpty) {
        await _persistPendingRevoke(
          token: oldToken,
          revocationSecret: oldSecret,
        );
      }
    }
  }

  Future<void> _persistPendingRevoke({
    required String token,
    required String revocationSecret,
  }) async {
    await _prefs.setString(
      pendingRevokeKey,
      jsonEncode({'token': token, 'revocationSecret': revocationSecret}),
    );
  }

  Future<void> _clearActiveTokenPrefs() async {
    await _prefs.remove(registeredTokenKey);
    await _prefs.remove(revocationSecretKey);
    await _prefs.remove(registeredUserIdKey);
  }
}

final pushTokenRegistrarProvider = Provider<PushTokenRegistrar>((ref) {
  return PushTokenRegistrar(
    apiClient: HttpPushTokenApiClient(ref.watch(httpApiServiceProvider)),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});
