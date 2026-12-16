import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/constants/network_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/services/analytics/crashlytics_service.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medito/services/secure_storage_service.dart';
import 'package:medito/mock/mock_http_api_service.dart';

// Event bus or callback type for auth events
typedef AuthStateCallback = void Function(AuthEvent event);

// Listener invoked synchronously whenever HttpApiService increments its authEpoch.
typedef AuthEpochListener = void Function(int epoch);

// Auth events that can be emitted
enum AuthEvent { forceLogout, recoverSession }

class HttpApiService {
  static HttpApiService? _instance;
  final _client = HttpClient();
  final _headers = <String, String>{};

  // NOTE on `_retryCount` (audit P0-1):
  //
  // This is intentionally a singleton-scoped counter, NOT per-request. It
  // tracks "successful refreshes followed by a failed retry, since the last
  // successful retry" — the "be extra forgiving when the user might be
  // coming back from background with expired tokens" behaviour referenced
  // by [_handleUnauthorizedResponse]. The counter increments only after a
  // refresh succeeded but the retried request itself failed, and resets on
  // a successful retry.
  //
  // Because Dart is single-threaded and [_refreshInFlight] serializes the
  // actual refresh work, there's no classic data race here. The "shared
  // state across requests" smell is real but the behaviour is intentional.
  // If you want to change this, also revisit the comment at line ~258
  // ("Much higher retry limit (up to 5) to be extra forgiving…") — that
  // intent goes hand-in-hand with the cross-request accumulation.
  //
  // Production data (Firebase Analytics `unexpected_logout_refresh_token_missing`)
  // shows ~15 users / 14 days hit the force-logout path. Tread carefully
  // — a "fix" here could regress these users in unexpected ways.
  var _retryCount = 0;

  late final AuthApiService _authService;

  /// Solo pruebas: servidor local en lugar de `contentBaseUrl`.
  final String? _baseUrlForTesting;
  static var _instanceCount = 0;
  final _instanceId = ++_instanceCount;

  // Add a lock to prevent concurrent token refresh attempts
  Future<void>? _refreshInFlight;
  int? _refreshInFlightEpoch;

  // List of callbacks to notify on auth events
  final List<AuthStateCallback> _authCallbacks = [];
  final List<AuthEpochListener> _authEpochListeners = [];

  // Supplies an access token (setting the auth header as a side effect) when
  // a request is about to go out without one. Registered by the auth
  // repository. On a cold start the header stays empty until the first
  // getToken(), so without this, early requests (stats, packs, home) went out
  // with no token, got a 401, and triggered a second, parallel refresh.
  Future<void> Function()? _tokenSupplier;

  // One supplier call is shared by every request waiting on it, and after a
  // failure (offline, auth host down) requests stop waiting for a while
  // instead of each re-running the full refresh-with-retries.
  Future<void>? _pendingTokenSupply;
  int? _pendingTokenSupplyEpoch;
  DateTime? _tokenSupplyFailedAt;
  static const _tokenSupplyTimeout = Duration(seconds: 10);
  static const _tokenSupplyCooldown = Duration(seconds: 30);

  // Bumped whenever local auth is cleared, so a refresh that was in flight
  // when the user signed out (or deleted their account) can't put the old
  // session's access token back on the header.
  int _authEpoch = 0;
  int get authEpoch => _authEpoch;
  int get currentAuthEpoch => _authEpoch;

  // NOTE: The dependency on `package:medito/mock/...` above is INTENTIONAL.
  // `lib/mock/` is not test code — it's a shipped demo environment that lets
  // contributors run the app without real API keys (see lib/mock/README.md
  // and the doc comment on `isMockMode`). The mock service extends this one
  // and is swapped in here at construction time, so production code does
  // import from `lib/mock/` by design. Do not "fix" this by deleting the
  // import or moving the mock folder out of lib/ without first replacing
  // the wiring (e.g. with a flavor or a Riverpod override).
  factory HttpApiService() {
    if (isMockMode) {
      _instance ??= MockHttpApiService();
    } else {
      _instance ??= HttpApiService._internal();
    }
    AppLogger.d(
      'HTTP',
      'Returning singleton instance #${_instance!._instanceId}',
    );
    return _instance!;
  }

  /// Public constructor intended for subclasses (e.g. MockHttpApiService)
  /// and tests. Delegates to the private `_internal` constructor to ensure
  /// consistent initialization logic. The optional [authService] parameter
  /// lets tests inject a fake [AuthApiService] without going through the
  /// singleton factory.
  HttpApiService.internal({
    AuthApiService? authService,
    @visibleForTesting String? baseUrlForTesting,
  }) : this._internal(
         authService: authService,
         baseUrlForTesting: baseUrlForTesting,
       );

  HttpApiService._internal({
    AuthApiService? authService,
    String? baseUrlForTesting,
  }) : _baseUrlForTesting = baseUrlForTesting {
    _authService =
        authService ?? AuthApiService(sessionEpochProvider: () => _authEpoch);
    AppLogger.d('HTTP', 'Creating new HttpApiService instance #$_instanceId');
    _client.connectionTimeout = kTimeoutDuration;
    _initializeHeaders();
  }

  // Register for auth events
  void addAuthCallback(AuthStateCallback callback) {
    _authCallbacks.add(callback);
  }

  // Remove auth callback
  void removeAuthCallback(AuthStateCallback callback) {
    _authCallbacks.remove(callback);
  }

  void addAuthEpochListener(AuthEpochListener listener) {
    if (!_authEpochListeners.contains(listener)) {
      _authEpochListeners.add(listener);
    }
  }

  void removeAuthEpochListener(AuthEpochListener listener) {
    _authEpochListeners.remove(listener);
  }

  void _notifyAuthEpochChanged() {
    final epoch = _authEpoch;
    for (final listener in List<AuthEpochListener>.of(_authEpochListeners)) {
      try {
        listener(epoch);
      } catch (e) {
        AppLogger.w('HTTP', 'Auth epoch listener failed: $e');
      }
    }
  }

  // Notify listeners of auth events
  void _notifyAuthEvent(AuthEvent event) {
    for (final callback in _authCallbacks) {
      callback(event);
    }
  }

  Future<void> recoverRejectedSession(int epoch) async {
    if (epoch != _authEpoch) return;
    // El primer rechazo invalida la sesión antes de esperar el almacenamiento.
    _authEpoch++;
    _notifyAuthEpochChanged();
    clearAuthHeader();
    _retryCount = 0;
    _tokenSupplyFailedAt = null;
    _pendingTokenSupply = null;
    _pendingTokenSupplyEpoch = null;
    _refreshInFlight = null;
    _refreshInFlightEpoch = null;
    AuthApiService.bumpSessionEpoch();

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(SharedPreferenceConstants.isLoggedIn) != true) return;

    await prefs.setBool(SharedPreferenceConstants.isLoggedIn, false);
    await StatsManager().clearAllStats(preservePending: true);
    await _authService.clearAuthTokens();
    await SecureStorageService().clearUserEmail();
    final hasSavedClient =
        prefs.getString(SharedPreferenceConstants.userId) != null;
    _notifyAuthEvent(
      hasSavedClient ? AuthEvent.recoverSession : AuthEvent.forceLogout,
    );
  }

  void _initializeHeaders() {
    AppLogger.d('HTTP', 'Initializing headers for instance #$_instanceId');
    _headers[kContentTypeHeader] = ContentType.json.toString();
  }

  void setAuthHeader(String accessToken) {
    AppLogger.d(
      'HTTP',
      'Setting auth header on instance #$_instanceId. HasAccessToken: ${accessToken.isNotEmpty}',
    );
    _headers[kAuthorizationHeader] = 'Bearer $accessToken';
    _tokenSupplyFailedAt = null;
  }

  /// Sets the auth header only if [expectedEpoch] still matches [_authEpoch].
  void setAuthHeaderForEpoch(String accessToken, int expectedEpoch) {
    if (expectedEpoch != _authEpoch) {
      AppLogger.w(
        'HTTP',
        'Ignoring stale setAuthHeader for epoch $expectedEpoch (current: $_authEpoch)',
      );
      return;
    }
    setAuthHeader(accessToken);
  }

  /// Replaces the active session token and increments [_authEpoch] so every
  /// in-flight request, retry, or token refresh from the previous session is
  /// discarded cleanly instead of leaking responses or overwriting headers.
  void replaceSessionAuthHeader(String? accessToken) {
    _authEpoch++;
    _retryCount = 0;
    _tokenSupplyFailedAt = null;
    _pendingTokenSupply = null;
    _pendingTokenSupplyEpoch = null;
    _refreshInFlight = null;
    _refreshInFlightEpoch = null;
    AuthApiService.bumpSessionEpoch();
    if (accessToken != null && accessToken.isNotEmpty) {
      setAuthHeader(accessToken);
    } else {
      clearAuthHeader();
    }
    _notifyAuthEpochChanged();
  }

  void setTokenSupplier(Future<void> Function() supplier) {
    _tokenSupplier = supplier;
  }

  /// Waits for an access token if the request would otherwise be sent
  /// without one. Failures are swallowed: the request then goes out as
  /// before and the 401 handling takes over.
  Future<void> _awaitAuthHeader({int? expectedEpoch}) async {
    final epoch = expectedEpoch ?? _authEpoch;
    if (epoch != _authEpoch) throw const UnauthorizedError();
    final supplier = _tokenSupplier;
    if (supplier == null || _headers.containsKey(kAuthorizationHeader)) return;
    final failedAt = _tokenSupplyFailedAt;
    if (failedAt != null &&
        DateTime.now().difference(failedAt) < _tokenSupplyCooldown) {
      return;
    }
    Future<void> pending;
    if (_pendingTokenSupply != null && _pendingTokenSupplyEpoch == epoch) {
      pending = _pendingTokenSupply!;
    } else {
      late final Future<void> created;
      created = supplier().timeout(_tokenSupplyTimeout).whenComplete(() {
        if (identical(_pendingTokenSupply, created)) {
          _pendingTokenSupply = null;
          _pendingTokenSupplyEpoch = null;
        }
      });
      _pendingTokenSupplyEpoch = epoch;
      _pendingTokenSupply = created;
      pending = created;
    }
    try {
      await pending;
    } catch (e) {
      if (epoch == _authEpoch) {
        _tokenSupplyFailedAt = DateTime.now();
      }
      AppLogger.w('HTTP', 'No access token before request: $e');
    }
    if (epoch != _authEpoch) throw const UnauthorizedError();
  }

  void clearAuthHeader() {
    AppLogger.d('HTTP', 'Clearing auth header on instance #$_instanceId');
    _headers.remove(kAuthorizationHeader);
  }

  /// Drops this service's whole view of the session: the header, its own
  /// [AuthApiService]'s tokens and any shared in-flight refresh. The
  /// synchronous part runs before the first await, so no request that starts
  /// afterwards can pick the old session back up.
  Future<void> clearLocalAuth() async {
    _authEpoch++;
    _retryCount = 0;
    clearAuthHeader();
    _tokenSupplyFailedAt = null;
    _pendingTokenSupply = null;
    _pendingTokenSupplyEpoch = null;
    _refreshInFlight = null;
    _refreshInFlightEpoch = null;
    AuthApiService.bumpSessionEpoch();
    _notifyAuthEpochChanged();
    await _authService.clearAuthTokens();
  }

  /// Test-only accessor for the singleton-scoped retry counter. See the
  /// comment on [_retryCount] for design notes.
  @visibleForTesting
  int get retryCountForTesting => _retryCount;

  /// Test-only setter to seed the retry counter so tests can exercise the
  /// "max retries reached → force logout" branch without setting up the full
  /// refresh + retry flow.
  @visibleForTesting
  set retryCountForTesting(int value) => _retryCount = value;

  @visibleForTesting
  Future<void> awaitAuthHeaderForTesting() => _awaitAuthHeader();

  /// Test-only accessor for the in-progress refresh flag.
  @visibleForTesting
  bool get isRefreshingTokenForTesting => _refreshInFlight != null;

  /// Test-only wrapper for the private refresh implementation. The token
  /// refresh logic is exercised by [_handleUnauthorizedResponse] in
  /// production; this wrapper lets tests verify the underlying lock and
  /// auth-service interactions in isolation, without standing up a full
  /// HTTP transport mock.
  @visibleForTesting
  Future<void> refreshTokenForTesting() => _refreshTokenThroughAuthService();

  Future<Map<String, dynamic>> getRequest(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async =>
      _handleRequest(() async => _client.getUrl(_buildUri(path, queryParams)));

  Future<Map<String, dynamic>> postRequest(String path, {dynamic body}) async =>
      _handleRequest(() async => _client.postUrl(_buildUri(path)), body: body);

  /// Sends a POST request that still delivers a decoded 2xx response body to
  /// [onStaleSessionResponse] when [_authEpoch] advances while the request is
  /// in flight, before throwing [UnauthorizedError]. Reserved for push-token
  /// registration so late server-issued `revocationSecret` values can be
  /// revoked immediately instead of leaking orphaned device tokens.
  Future<Map<String, dynamic>> postRequestWithStaleSessionCallback(
    String path, {
    dynamic body,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) async => _handleRequest(
    () async => _client.postUrl(_buildUri(path)),
    body: body,
    onStaleSessionResponse: onStaleSessionResponse,
  );

  Future<Map<String, dynamic>> patchRequest(String path, {dynamic body}) async =>
      _handleRequest(() async => _client.patchUrl(_buildUri(path)), body: body);

  Future<Map<String, dynamic>> putRequest(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => _handleRequest(
    () async => _client.putUrl(_buildUri(endpoint)),
    body: body,
    headers: headers,
  );

  Future<Map<String, dynamic>> postRequestWithTimeout(
    String path, {
    dynamic body,
    required Duration timeout,
  }) => _handleRequest(
    () => _client.postUrl(_buildUri(path)),
    body: body,
    timeout: timeout,
  );

  Future<Map<String, dynamic>> deleteRequest(
    String path, {
    dynamic body,
  }) async => _handleRequest(
    () async => _client.deleteUrl(_buildUri(path)),
    body: body,
  );

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    return Uri.parse(
      '${_baseUrlForTesting ?? contentBaseUrl}$path',
    ).replace(queryParameters: queryParams);
  }

  Uri _buildAuthUri(String path) {
    return Uri.parse('$authBaseUrl$path');
  }

  /// The access token requests currently go out with, if any.
  String? get accessToken {
    final header = _headers[kAuthorizationHeader];
    const prefix = 'Bearer ';
    return header != null && header.startsWith(prefix)
        ? header.substring(prefix.length)
        : null;
  }

  /// Asks the server to end the session [accessToken] belongs to (the server
  /// deletes the session named by the token's `jti`). Local auth state is not
  /// touched: the auth repository clears it first, so sign-out never waits on
  /// the network — which is why the token has to be passed in.
  Future<void> signOut(String accessToken) async {
    AppLogger.i('HTTP', 'Ending server session');

    try {
      final request = await _client.postUrl(
        _buildAuthUri(HTTPConstants.authTokensSignout),
      );
      request.headers.set(kContentTypeHeader, ContentType.json.toString());
      request.headers.set(kAuthorizationHeader, 'Bearer $accessToken');

      final response = await request.close().timeout(kTimeoutDuration);
      await response.drain<void>();

      if (response.statusCode >= HttpStatus.multipleChoices) {
        AppLogger.w(
          'HTTP',
          'Signout request failed. Status: ${response.statusCode}',
        );
      } else {
        AppLogger.i('HTTP', 'Server session ended');
      }
    } catch (e, stackTrace) {
      AppLogger.e('HTTP', 'Signout request error', e, stackTrace);
    }
  }

  Future<Map<String, dynamic>> _handleRequest(
    Future<HttpClientRequest> Function() requestBuilder, {
    dynamic body,
    Map<String, String>? headers,
    Duration? timeout,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) async {
    final epoch = _authEpoch;
    try {
      await _awaitAuthHeader(expectedEpoch: epoch);
      if (epoch != _authEpoch) throw const UnauthorizedError();
      final request = await requestBuilder();
      if (epoch != _authEpoch) {
        request.abort();
        throw const UnauthorizedError();
      }
      _headers.forEach(request.headers.set);
      headers?.forEach(request.headers.set);

      AppLogger.d(
        'HTTP',
        'Request headers set. Instance: $_instanceId, HasAuth: ${request.headers.value(kAuthorizationHeader) != null}',
      );

      if (body != null) {
        final encodedBody = jsonEncode(body);
        // add() with explicit UTF-8: write() encodes as Latin-1 unless the
        // content-type carries a charset, and throws on any char > U+00FF.
        request.add(utf8.encode(encodedBody));
      }

      final (response, content) = await _readResponse(request, timeout);

      AppLogger.d(
        'HTTP',
        'Response received. Instance: $_instanceId, Status: ${response.statusCode}, Length: ${content.length}',
      );

      if (epoch != _authEpoch) {
        _deliverStaleSessionResponseIf2xx(
          response.statusCode,
          content,
          onStaleSessionResponse,
        );
        throw const UnauthorizedError();
      }
      if (response.statusCode == HttpStatus.unauthorized) {
        final result = await _handleUnauthorizedResponse(
          response.statusCode,
          requestBuilder,
          body,
          epoch,
          timeout,
          headers: headers,
          onStaleSessionResponse: onStaleSessionResponse,
        );
        if (epoch != _authEpoch) {
          if (onStaleSessionResponse != null) {
            try {
              onStaleSessionResponse(result);
            } catch (e) {
              AppLogger.w(
                'HTTP',
                'Failed to deliver stale session response callback: $e',
              );
            }
          }
          throw const UnauthorizedError();
        }
        return result;
      }

      if (response.statusCode >= HttpStatus.multipleChoices) {
        throw _errorFor(response.statusCode, content, request.uri);
      }

      _retryCount = 0;
      return content.isEmpty ? {} : _parseResponseContent(content);
    } on ApiRejectedError {
      // Rechazo con motivo (403/409/422/429 con `code`): llega tal cual a
      // quien llamó, para que la pantalla diga qué pasó.
      rethrow;
    } on SocketException catch (e, stackTrace) {
      AppLogger.e('HTTP', 'Network Error (SocketException)', e, stackTrace);
      final error = NetworkConnectionError.fromSocketException(e);
      CrashlyticsService().recordNetworkFailure(
        error,
        stackTrace,
        host: Uri.tryParse(contentBaseUrl)?.host,
        source: 'HttpApi',
      );
      throw error;
    } on NetworkConnectionError catch (e, stackTrace) {
      AppLogger.e(
        'HTTP',
        'Network Error (NetworkConnectionError)',
        e,
        stackTrace,
      );
      throw NetworkConnectionError(originalException: e);
    } on TimeoutException catch (e, stackTrace) {
      AppLogger.e('HTTP', 'Request Timeout', e, stackTrace);
      throw const TimeoutError();
    } on HttpException catch (e, stackTrace) {
      AppLogger.e('HTTP', 'HTTP exception', e, stackTrace);
      throw Exception('HTTP exception');
    } catch (e, stackTrace) {
      if (e is ConflictError || e is UnauthorizedError) {
        rethrow;
      }
      AppLogger.e('HTTP', 'Unexpected error in _handleRequest', e, stackTrace);
      throw const UnknownError();
    }
  }

  /// El único lector de respuestas con error, para la primera petición y
  /// para el reintento después de renovar el token (CM-20). Un 403, 409,
  /// 422 o 429 cuyo cuerpo es JSON con un `code` de texto es un
  /// [ApiRejectedError]. En la comunidad social (`community/...`) también
  /// lo es un 404 con `code: "not_found"`, para decir «ya no está
  /// disponible» en vez de guardar el envío para reintentar. Todo lo demás
  /// se comporta como siempre.
  AppError _errorFor(int statusCode, String content, Uri uri) {
    const rejected = {
      HttpStatus.forbidden,
      HttpStatus.conflict,
      HttpStatus.unprocessableEntity,
      HttpStatus.tooManyRequests,
    };
    final socialNotFound =
        statusCode == HttpStatus.notFound && _isSocialRoute(uri);
    final dreamYogaNotFound =
        statusCode == HttpStatus.notFound && _isDreamYogaRoute(uri);
    final accountEmailBadRequest =
        statusCode == HttpStatus.badRequest && _isAccountEmailRoute(uri);
    if ((rejected.contains(statusCode) ||
            socialNotFound ||
            dreamYogaNotFound ||
            accountEmailBadRequest) &&
        content.isNotEmpty) {
      try {
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          final code = decoded['code'];
          if (code is String &&
              code.isNotEmpty &&
              (!socialNotFound || code == 'not_found')) {
            final retry = decoded['retryAfterSeconds'];
            final message = decoded['error'];
            AppLogger.w('HTTP', 'Request rejected: $statusCode $code');
            return ApiRejectedError(
              statusCode: statusCode,
              code: code,
              retryAfterSeconds: retry is num && retry >= 0
                  ? retry.ceil()
                  : null,
              message: message is String && message.trim().isNotEmpty
                  ? message
                  : const UnknownError().message,
            );
          }
        }
      } on FormatException {
        // Cuerpo que no es JSON: se trata como cualquier otro error.
      }
    }
    return _handleErrorResponse(statusCode);
  }

  /// Rutas de la comunidad social: `.../community/<sección>/...`. Las de
  /// calendario, noticias y textos no llevan `community/` en la ruta.
  static bool _isSocialRoute(Uri uri) {
    final segments = uri.pathSegments;
    final index = segments.indexOf('community');
    return index >= 0 && index < segments.length - 1;
  }

  /// Rutas de Yoga de los Sueños (`.../dream-yoga/...`): conservan códigos 404
  /// distintos como `feature_disabled`, `entry_not_found`, `prospective_day_not_found`
  /// y `target_not_found`.
  static bool _isDreamYogaRoute(Uri uri) {
    return uri.pathSegments.contains('dream-yoga') ||
        uri.path.contains('dream-yoga');
  }

  /// Rutas de vinculación/recuperación por correo (`.../account/link-email/...`):
  /// conservan rechazos 400 con código estructurado como `invalid_otp`.
  static bool _isAccountEmailRoute(Uri uri) {
    final path = uri.path.toLowerCase();
    return path.contains('/account/link-email/') ||
        path.contains('/account/email/') ||
        (uri.pathSegments.contains('account') &&
            (uri.pathSegments.contains('link-email') ||
                uri.pathSegments.contains('email')));
  }

  Future<(HttpClientResponse, String)> _readResponse(
    HttpClientRequest request,
    Duration? timeout,
  ) async {
    if (timeout == null) {
      final response = await request.close().timeout(kTimeoutDuration);
      return (response, await utf8.decodeStream(response));
    }

    Future<(HttpClientResponse, String)> read() async {
      final response = await request.close();
      return (response, await utf8.decodeStream(response));
    }

    return read().timeout(
      timeout,
      onTimeout: () {
        request.abort();
        throw TimeoutException('Se agotó el tiempo de la solicitud', timeout);
      },
    );
  }

  AppError _handleErrorResponse(int statusCode) {
    AppLogger.w('HTTP', 'HTTP Error $statusCode');

    return switch (statusCode) {
      HttpStatus.notFound => const NotFoundError(),
      HttpStatus.unauthorized => const UnauthorizedError(),
      HttpStatus.conflict => const ConflictError(),
      >= 500 => const ServerError(),
      _ => const UnknownError(),
    };
  }

  Map<String, dynamic> _parseResponseContent(String content) {
    final decoded = jsonDecode(content);
    return decoded is Map<String, dynamic> ? decoded : {'results': decoded};
  }

  void _deliverStaleSessionResponseIf2xx(
    int statusCode,
    String content,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  ) {
    if (onStaleSessionResponse == null) return;
    if (statusCode < HttpStatus.ok ||
        statusCode >= HttpStatus.multipleChoices) {
      return;
    }
    try {
      final decoded = content.isEmpty
          ? <String, dynamic>{}
          : _parseResponseContent(content);
      onStaleSessionResponse(decoded);
    } catch (e) {
      AppLogger.w(
        'HTTP',
        'Failed to deliver stale session response callback: $e',
      );
    }
  }

  Future<Map<String, dynamic>> _handleUnauthorizedResponse(
    int statusCode,
    Future<HttpClientRequest> Function() requestBuilder,
    dynamic body,
    int epoch,
    Duration? timeout, {
    Map<String, String>? headers,
    void Function(dynamic staleBody)? onStaleSessionResponse,
  }) async {
    AppLogger.w(
      'HTTP',
      'Unauthorized response (401) - retry count: $_retryCount',
    );
    await _addHttpDebugLog(
      'Unauthorized response (401) - retry count: $_retryCount',
    );

    // Much higher retry limit (up to 5) to be extra forgiving
    // when user might be coming back from background with expired tokens
    const maxBackgroundRetries = 5;
    if (_retryCount >= maxBackgroundRetries) {
      AppLogger.w(
        'HTTP',
        'Max retries ($maxBackgroundRetries) reached for request after auth error',
      );
      await _addHttpDebugLog(
        'Max retries ($maxBackgroundRetries) reached - FORCING LOGOUT (removed)',
      );
      throw const UnauthorizedError();
    }

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(SharedPreferenceConstants.isLoggedIn) != true) {
      throw const UnauthorizedError();
    }

    try {
      AppLogger.i('HTTP', 'Refreshing token through auth service...');

      // Add a slight delay between retries to avoid hammering the server
      if (_retryCount > 0) {
        await Future.delayed(Duration(milliseconds: 500 * _retryCount));
      }

      // Use the refreshTokenThroughAuthService method
      if (epoch != _authEpoch) throw const UnauthorizedError();
      await _refreshTokenThroughAuthService(expectedEpoch: epoch);
      if (epoch != _authEpoch) throw const UnauthorizedError();

      await _addHttpDebugLog(
        'Token refresh successful - attempt ${_retryCount + 1}',
      );
      if (epoch != _authEpoch) throw const UnauthorizedError();

      // Increment retry count and retry the original request with new token
      _retryCount++;

      // Create a new request with updated headers
      if (epoch != _authEpoch) throw const UnauthorizedError();
      final request = await requestBuilder();
      if (epoch != _authEpoch) {
        request.abort();
        throw const UnauthorizedError();
      }
      _headers.forEach(request.headers.set);
      headers?.forEach(request.headers.set);

      if (body != null) {
        final encodedBody = jsonEncode(body);
        // add() with explicit UTF-8: write() encodes as Latin-1 unless the
        // content-type carries a charset, and throws on any char > U+00FF.
        request.add(utf8.encode(encodedBody));
      }

      final (response, content) = await _readResponse(request, timeout);
      if (epoch != _authEpoch) {
        _deliverStaleSessionResponseIf2xx(
          response.statusCode,
          content,
          onStaleSessionResponse,
        );
        throw const UnauthorizedError();
      }

      if (response.statusCode >= HttpStatus.multipleChoices) {
        if (response.statusCode == HttpStatus.conflict) _retryCount = 0;
        var errorMsg =
            'Request still failing after token refresh: ${response.statusCode}';
        AppLogger.w('HTTP', errorMsg);
        await _addHttpDebugLog(errorMsg);
        if (epoch != _authEpoch) {
          throw const UnauthorizedError();
        }
        throw _errorFor(response.statusCode, content, request.uri);
      }

      // Successfully completed the request after token refresh, reset retry counter
      if (epoch != _authEpoch) {
        _deliverStaleSessionResponseIf2xx(
          response.statusCode,
          content,
          onStaleSessionResponse,
        );
        throw const UnauthorizedError();
      }
      _retryCount = 0;
      AppLogger.i('HTTP', 'Request successful after token refresh');
      await _addHttpDebugLog('Request successful after token refresh');
      if (epoch != _authEpoch) {
        _deliverStaleSessionResponseIf2xx(
          response.statusCode,
          content,
          onStaleSessionResponse,
        );
        throw const UnauthorizedError();
      }
      return content.isEmpty ? {} : _parseResponseContent(content);
    } on NetworkConnectionError {
      // Don't log out on connection issues - let the user retry when connection is available
      AppLogger.w(
        'HTTP',
        'No internet connection during token refresh attempt',
      );
      await _addHttpDebugLog('No internet connection during token refresh');
      rethrow;
    } catch (e, stackTrace) {
      AppLogger.e('HTTP', 'Token refresh process failed', e, stackTrace);

      if (epoch != _authEpoch) rethrow;
      await _addHttpDebugLog('Token refresh error: ${e.runtimeType}');

      rethrow;
    }
  }

  // Store debug logs in shared preferences for debugging auth issues
  Future<void> _addHttpDebugLog(String logEntry) async {
    // Only log in debug mode
    if (!kDebugMode) return;

    try {
      var prefs = await SharedPreferences.getInstance();
      var logs = prefs.getStringList('auth_debug_logs') ?? [];

      // Keep last 50 logs
      if (logs.length > 50) {
        logs = logs.sublist(logs.length - 50);
      }

      var timestamp = DateTime.now().toIso8601String();
      logs.add('$timestamp: [HTTP] $logEntry');
      await prefs.setStringList('auth_debug_logs', logs);

      // We don't need to log that we added a log entry using the same mechanism
    } catch (e, stackTrace) {
      AppLogger.e('HTTP', 'Error saving debug log', e, stackTrace);
    }
  }

  void addDeviceHeaders(Map<String, String> headers) {
    var authHeader = _headers[kAuthorizationHeader];
    _headers.addAll(headers);
    if (authHeader != null) {
      _headers[kAuthorizationHeader] = authHeader;
    }
  }

  // Expose a diagnostic method to validate token refresh flow
  Future<Map<String, dynamic>> diagnoseSecurity() async {
    var diagnosticInfo = <String, dynamic>{
      'timestamp': DateTime.now().toString(),
      'has_auth_header': _headers.containsKey(kAuthorizationHeader),
    };

    try {
      // Check shared preferences for login state
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn =
          prefs.getBool(SharedPreferenceConstants.isLoggedIn) ?? false;
      diagnosticInfo['is_logged_in'] = isLoggedIn;

      // Check if refresh token exists by trying to get it
      final refreshToken = await _authService.getStoredRefreshToken();
      diagnosticInfo['refresh_token_exists'] = refreshToken != null;
      // Log comprehensive diagnostic info
      AppLogger.i('HTTP', 'Security diagnosis: ${jsonEncode(diagnosticInfo)}');
    } catch (e, stackTrace) {
      diagnosticInfo['error'] = e.toString();
      AppLogger.e('HTTP', 'Error during security diagnosis', e, stackTrace);
    }

    return diagnosticInfo;
  }

  Future<void> _refreshTokenThroughAuthService({int? expectedEpoch}) {
    final targetEpoch = expectedEpoch ?? _authEpoch;
    if (targetEpoch != _authEpoch) {
      return Future<void>.error(const UnauthorizedError());
    }
    if (_refreshInFlight != null && _refreshInFlightEpoch == targetEpoch) {
      return _refreshInFlight!;
    }
    late final Future<void> created;
    created = _refreshToken(targetEpoch).whenComplete(() {
      if (identical(_refreshInFlight, created)) {
        _refreshInFlight = null;
        _refreshInFlightEpoch = null;
      }
    });
    _refreshInFlightEpoch = targetEpoch;
    _refreshInFlight = created;
    return created;
  }

  Future<void> _refreshToken(int epoch) async {
    if (epoch != _authEpoch) throw const UnauthorizedError();
    final prefs = await SharedPreferences.getInstance();
    if (epoch != _authEpoch) throw const UnauthorizedError();
    if (prefs.getBool(SharedPreferenceConstants.isLoggedIn) != true) {
      throw const UnauthorizedError();
    }
    try {
      final refreshToken = await _authService.getStoredRefreshToken();
      if (epoch != _authEpoch) throw const UnauthorizedError();
      if (refreshToken == null) throw const RefreshTokenError();

      final tokens = await _authService.refreshToken(refreshToken);
      if (epoch != _authEpoch) throw const UnauthorizedError();
      setAuthHeaderForEpoch(tokens.accessToken, epoch);
    } on RefreshTokenError {
      await recoverRejectedSession(epoch);
      rethrow;
    }
  }
}
