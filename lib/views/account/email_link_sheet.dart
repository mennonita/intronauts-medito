import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/notifications/push_token_registrar.dart';
import 'package:medito/services/secure_storage_service.dart';
import 'package:medito/services/stats_service.dart';
import 'package:medito/services/subscription/revenuecat_purchase_client.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/utils.dart';

/// Resultado de confirmar el código OTP para vincular o recuperar correo.
class EmailLinkConfirmResult {
  const EmailLinkConfirmResult({
    required this.reloadState,
    this.email,
    this.accessToken,
    this.refreshToken,
    this.stateVersion,
  });

  final bool reloadState;
  final String? email;
  final String? accessToken;
  final String? refreshToken;
  final int? stateVersion;

  factory EmailLinkConfirmResult.fromJson(Map<String, dynamic> json) {
    final versionRaw = json['stateVersion'] ?? json['state_version'];
    return EmailLinkConfirmResult(
      reloadState: json['reloadState'] == true || json['reload_state'] == true,
      email: (json['email'] ?? json['verifiedEmail'])?.toString(),
      accessToken: (json['accessToken'] ?? json['access_token'])?.toString(),
      refreshToken: (json['refreshToken'] ?? json['refresh_token'])?.toString(),
      stateVersion: versionRaw is num ? versionRaw.toInt() : null,
    );
  }
}

/// Cliente para el flujo OTP `/account/link-email/request` y `/confirm`.
abstract class EmailLinkClient {
  Future<void> requestCode(String email);
  Future<EmailLinkConfirmResult> confirmCode({
    required String email,
    required String code,
  });
}

class HttpEmailLinkClient implements EmailLinkClient {
  HttpEmailLinkClient(this._http);

  final HttpApiService _http;

  static const _requestPath = 'account/link-email/request';
  static const _confirmPath = 'account/link-email/confirm';

  @override
  Future<void> requestCode(String email) async {
    await _http.postRequest(_requestPath, body: {'email': email});
  }

  @override
  Future<EmailLinkConfirmResult> confirmCode({
    required String email,
    required String code,
  }) async {
    final response = await _http.postRequest(
      _confirmPath,
      body: {'email': email, 'code': code},
    );
    return EmailLinkConfirmResult.fromJson(response);
  }
}

final emailLinkClientProvider = Provider<EmailLinkClient>((ref) {
  return HttpEmailLinkClient(ref.watch(httpApiServiceProvider));
});

/// Abre el panel modal para vincular correo electrónico o recuperar una cuenta.
Future<bool?> showEmailLinkSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const EmailLinkSheet(),
  );
}

/// Flujo OTP de dos pasos para vincular correo o recuperar una cuenta existente.
///
/// Cuando el servidor responde `reloadState: true`, renueva tokens y recarga
/// `meProvider`, `statsProvider`, favoritos y comunidad ANTES de cualquier envío
/// de sincronización posterior.
class EmailLinkSheet extends ConsumerStatefulWidget {
  const EmailLinkSheet({super.key, this.onCompleted});

  final VoidCallback? onCompleted;

  @override
  ConsumerState<EmailLinkSheet> createState() => _EmailLinkSheetState();
}

class _EmailLinkSheetState extends ConsumerState<EmailLinkSheet> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  bool _codeSent = false;
  bool _submitting = false;
  String? _error;
  String? _statusMessage;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String _mapError(AppLocalizations l10n, Object error) {
    if (error is ApiRejectedError) {
      return switch (error.code) {
        'recovery_merge_blocked_non_empty_account' =>
          l10n.emailLinkErrorMergeBlocked,
        'invalid_otp' || 'invalid_code' || 'code_expired' =>
          l10n.emailLinkErrorInvalidCode,
        'rate_limited' => l10n.emailLinkErrorRateLimited,
        _ => error.message.isNotEmpty ? error.message : l10n.emailLinkErrorGeneric,
      };
    }
    if (error is RateLimitError) {
      return l10n.emailLinkErrorRateLimited;
    }
    return l10n.emailLinkErrorGeneric;
  }

  Future<void> _requestCode() async {
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim().toLowerCase();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = l10n.emailLinkErrorInvalidEmail);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(emailLinkClientProvider).requestCode(email);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _codeSent = true;
        _statusMessage = l10n.emailLinkCodeSent(email);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = _mapError(l10n, e);
      });
    }
  }

  Future<void> _confirmCode() async {
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim().toLowerCase();
    final code = _codeController.text.trim();
    if (code.length < 4) {
      setState(() => _error = l10n.emailLinkErrorInvalidCode);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    // Captura el ProviderContainer antes del await para que la recuperación
    // termine de instalar tokens y recargar estado aunque la hoja se cierre.
    final container = ProviderScope.containerOf(context, listen: false);
    final client = container.read(emailLinkClientProvider);

    final sourceAccountId = () {
      try {
        final id = container.read(meProvider).value?.id.trim();
        if (id != null && id.isNotEmpty) return id;
      } catch (_) {}
      try {
        final serverId = container
            .read(sharedPreferencesProvider)
            .getString(SharedPreferenceConstants.serverUserId)
            ?.trim();
        if (serverId != null && serverId.isNotEmpty) return serverId;
      } catch (_) {}
      return null;
    }();

    final http = container.read(httpApiServiceProvider);
    final authEpochBeforeConfirm = http.authEpoch;

    // DY-05B: guarda marcador durable en disco ANTES de confirmar el OTP en el
    // servidor para no perder audios locales si la app cae durante el merge.
    // Si existen audios locales y no se puede persistir el marcador, bloquea la
    // confirmación en lugar de continuar con riesgo de dejarlos inaccesibles.
    if (sourceAccountId != null && sourceAccountId.isNotEmpty) {
      final lifecycle = container.read(dreamYogaLifecycleProvider);
      try {
        await lifecycle.prepareEmailRecovery(sourceAccountId: sourceAccountId);
      } catch (e) {
        final hasLocalAudio = await lifecycle
            .hasLocalAudioForAccount(accountId: sourceAccountId)
            .catchError((_) => e is! MissingPluginException);
        if (hasLocalAudio || e is! MissingPluginException) {
          AppLogger.e(
            'ACCOUNT',
            'No se pudo guardar marcador durable de Yoga de los Sueños; se detiene la confirmación: $e',
          );
          if (!mounted) return;
          setState(() {
            _submitting = false;
            _error = l10n.emailLinkErrorGeneric;
          });
          return;
        }
        AppLogger.w(
          'ACCOUNT',
          'Canal nativo de almacenamiento no disponible sin audio local: $e',
        );
      }
    }

    try {
      final result = await client.confirmCode(email: email, code: code);
      await _applyConfirmedSession(
        container,
        result,
        fallbackEmail: email,
        dreamYogaSourceAccountId: sourceAccountId,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _statusMessage = result.reloadState
            ? l10n.emailLinkSuccessRecovered
            : l10n.emailLinkSuccess;
      });
      widget.onCompleted?.call();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      // Rechazo definitivo del servidor (OTP inválido/expirado, merge bloqueado,
      // rate limit): solo retira el marcador si seguimos en la misma época HTTP
      // y la misma cuenta de origen. En errores ambiguos o cambio de sesión el
      // marcador se conserva.
      if (sourceAccountId != null &&
          sourceAccountId.isNotEmpty &&
          (e is ApiRejectedError || e is RateLimitError) &&
          http.authEpoch == authEpochBeforeConfirm) {
        final currentMeId = () {
          try {
            return container.read(meProvider).value?.id.trim() ?? '';
          } catch (_) {
            return '';
          }
        }();
        final currentGuardId = () {
          try {
            return container
                .read(dreamYogaSessionGuardProvider)
                .confirmedAccountId;
          } catch (_) {
            return '';
          }
        }();
        final stillSameAccount =
            (currentMeId.isEmpty || currentMeId == sourceAccountId) &&
            (currentGuardId.isEmpty || currentGuardId == sourceAccountId);
        if (stillSameAccount) {
          try {
            await container
                .read(dreamYogaLifecycleProvider)
                .cancelEmailRecoveryForSameAccount(
                  sourceAccountId: sourceAccountId,
                );
          } catch (_) {}
        }
      }
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = _mapError(l10n, e);
      });
    }
  }

  Future<void> _applyConfirmedSession(
    ProviderContainer container,
    EmailLinkConfirmResult result, {
    required String fallbackEmail,
    String? dreamYogaSourceAccountId,
  }) async {
    final http = container.read(httpApiServiceProvider);
    final prefs = container.read(sharedPreferencesProvider);
    final linkedEmail = (result.email ?? fallbackEmail).trim();
    final hasNewAccessToken =
        result.accessToken != null && result.accessToken!.isNotEmpty;
    final hasNewRefreshToken =
        result.refreshToken != null && result.refreshToken!.isNotEmpty;
    final shouldRotateSession =
        result.reloadState || hasNewAccessToken || hasNewRefreshToken;

    final previousUserId = () {
      try {
        final id = container.read(meProvider).value?.id.trim();
        if (id != null && id.isNotEmpty) return id;
      } catch (_) {}
      final serverId = prefs
          .getString(SharedPreferenceConstants.serverUserId)
          ?.trim();
      if (serverId != null && serverId.isNotEmpty) return serverId;
      return prefs.getString(SharedPreferenceConstants.userId)?.trim();
    }();

    if (result.reloadState) {
      // Pausa envíos locales viejos antes de instalar los nuevos tokens y sella
      // claves heredadas sin ámbito para que la cuenta recuperada no las herede.
      container
          .read(favoritesNotifierProvider.notifier)
          .pauseForSessionRecovery();
      await FavoritesRepositoryImpl.sealLegacyFavoritesForAccountSwitch(
        prefs,
        previousUserId: previousUserId,
      );
    }

    AuthRepository? authRepo;
    try {
      authRepo = container.read(authRepositorySyncProvider);
    } catch (_) {
      authRepo = null;
    }

    if (shouldRotateSession) {
      // Invalida la generación previa tanto en AuthRepository como en HttpApiService
      // para descartar respuestas o refreshes rezagados de la sesión anterior.
      authRepo?.resetAuthState();
      http.replaceSessionAuthHeader(
        hasNewAccessToken ? result.accessToken! : null,
      );
      // Invalida síncronamente la identidad en tienda (RevenueCat), pausa
      // SubscriptionNotifier para la nueva época HTTP y limpia caché de
      // suscripciones en el mismo instante en que rotan las credenciales HTTP
      // (antes de esperar /me), evitando compras o re-configuraciones bajo la
      // cuenta previa en caché.
      try {
        container
            .read(subscriptionSessionRotationLockProvider)
            .pauseForEpoch(http.authEpoch);
        if (container.exists(subscriptionProvider)) {
          container
              .read(subscriptionProvider.notifier)
              .pauseForSessionRotation(expectedAuthEpoch: http.authEpoch);
        }
        final purchaseClient = container.read(
          subscriptionPurchaseClientProvider,
        );
        if (purchaseClient is RevenueCatPurchaseClient) {
          purchaseClient.invalidateSessionIdentity();
        }
        container
            .read(subscriptionServiceProvider)
            .invalidateForAccountSwitch();
        unawaited(purchaseClient.logOut());
      } catch (_) {}
    }

    final expectedAuthEpoch = AuthApiService.sessionEpoch;
    final expectedHttpEpoch = http.authEpoch;

    if (hasNewRefreshToken) {
      try {
        await SecureStorageService().storeRefreshToken(
          result.refreshToken!,
          expectedEpoch: expectedAuthEpoch,
          currentEpoch: () =>
              (AuthApiService.sessionEpoch == expectedAuthEpoch &&
                  http.authEpoch == expectedHttpEpoch)
              ? expectedAuthEpoch
              : expectedAuthEpoch + 1,
        );
      } catch (e) {
        AppLogger.w(
          'ACCOUNT',
          'No se pudo guardar refresh token tras vincular: $e',
        );
      }
      await prefs.setBool(SharedPreferenceConstants.isLoggedIn, true);
    } else if (hasNewAccessToken) {
      await prefs.setBool(SharedPreferenceConstants.isLoggedIn, true);
    }

    if (linkedEmail.isNotEmpty) {
      await prefs.setString(SharedPreferenceConstants.userEmail, linkedEmail);
      try {
        await SecureStorageService().storeUserEmail(linkedEmail);
      } catch (_) {}
    }

    if (shouldRotateSession && authRepo != null) {
      try {
        await authRepo.initializeUser();
      } catch (e) {
        AppLogger.w(
          'ACCOUNT',
          'No se pudo reinicializar el usuario tras recuperar sesión: $e',
        );
      }
    }

    if (result.reloadState) {
      await StatsService(httpApiService: http, prefs: prefs).clearStateVersion();
      if (!hasNewAccessToken && authRepo != null) {
        try {
          await authRepo.getToken();
        } catch (e) {
          AppLogger.w(
            'ACCOUNT',
            'No se pudo refrescar token tras recuperar: $e',
          );
        }
      }
      container.invalidate(meProvider);
      container.invalidate(statsProvider);
      container.read(socialGenerationProvider.notifier).bump();
      container.invalidate(featuresProvider);
    } else {
      container.invalidate(meProvider);
    }

    if (!result.reloadState &&
        !shouldRotateSession &&
        dreamYogaSourceAccountId != null &&
        dreamYogaSourceAccountId.isNotEmpty) {
      // Vinculación definitiva sin cambio de cuenta: retira el marcador durable.
      try {
        await container
            .read(dreamYogaLifecycleProvider)
            .cancelEmailRecoveryForSameAccount(
              sourceAccountId: dreamYogaSourceAccountId,
            );
      } catch (_) {}
    }

    String? recoveredUserId;
    final meEpochBeforeAwait = http.authEpoch;
    try {
      final me = await container.read(meProvider.future);
      final meResolvedEpoch = readMeModelAuthEpoch(me) ?? meEpochBeforeAwait;
      if (me.id.isNotEmpty && meResolvedEpoch == http.authEpoch) {
        recoveredUserId = me.id;
        if (shouldRotateSession && http.authEpoch == expectedHttpEpoch) {
          container
              .read(subscriptionSessionRotationLockProvider)
              .confirmForEpoch(expectedHttpEpoch);
          if (container.exists(subscriptionProvider)) {
            container.invalidate(subscriptionProvider);
          }
        }
        if (result.reloadState) {
          await prefs.setString(SharedPreferenceConstants.serverUserId, me.id);
        }
        if (dreamYogaSourceAccountId != null &&
            dreamYogaSourceAccountId.isNotEmpty &&
            me.id == dreamYogaSourceAccountId) {
          try {
            await container
                .read(dreamYogaLifecycleProvider)
                .cancelEmailRecoveryForSameAccount(
                  sourceAccountId: dreamYogaSourceAccountId,
                );
          } catch (_) {}
        }
        try {
          await container
              .read(dreamYogaLifecycleProvider)
              .onSessionConfirmed(
                currentAccountId: me.id,
                authEpoch: meResolvedEpoch,
              );
        } catch (e) {
          AppLogger.w(
            'ACCOUNT',
            'No se pudo reconciliar audio local de Yoga de los Sueños tras recuperar: $e',
          );
        }
        await container.read(pushTokenRegistrarProvider).onSessionReady(me.id);
      }
    } catch (e) {
      AppLogger.w(
        'ACCOUNT',
        'No se pudo sincronizar perfil/push tras confirmar correo: $e',
      );
    }

    if (result.reloadState &&
        recoveredUserId != null &&
        recoveredUserId.isNotEmpty) {
      container.invalidate(favoritesRepositoryProvider);
      container.invalidate(favoritesNotifierProvider);
    } else if ((result.reloadState || shouldRotateSession) &&
        (recoveredUserId == null || recoveredUserId.isEmpty)) {
      // Mantiene FavoritesNotifier y SubscriptionNotifier pausados si /me falló
      // tras rotar credenciales, y solo los reactiva cuando /me confirme la nueva cuenta.
      late final ProviderSubscription<AsyncValue<MeModel>> meSub;
      var retryMeStartEpoch = http.authEpoch;
      meSub = container.listen<AsyncValue<MeModel>>(meProvider, (prev, next) {
        if (next.isLoading) {
          if (prev == null || !prev.isLoading) {
            retryMeStartEpoch = http.authEpoch;
          }
          return;
        }
        final nextModel = next.value;
        final nextId = nextModel?.id.trim() ?? '';
        if (!next.hasError && nextModel != null && nextId.isNotEmpty) {
          final resolvedEpoch =
              readMeModelAuthEpoch(nextModel) ?? retryMeStartEpoch;
          if (resolvedEpoch != http.authEpoch) {
            return;
          }
          meSub.close();
          if (shouldRotateSession && http.authEpoch == expectedHttpEpoch) {
            container
                .read(subscriptionSessionRotationLockProvider)
                .confirmForEpoch(expectedHttpEpoch);
            if (container.exists(subscriptionProvider)) {
              container.invalidate(subscriptionProvider);
            }
          }
          if (result.reloadState) {
            unawaited(
              prefs.setString(SharedPreferenceConstants.serverUserId, nextId),
            );
            container.invalidate(favoritesRepositoryProvider);
            container.invalidate(favoritesNotifierProvider);
          }
          if (dreamYogaSourceAccountId != null &&
              dreamYogaSourceAccountId.isNotEmpty &&
              nextId == dreamYogaSourceAccountId) {
            unawaited(
              container
                  .read(dreamYogaLifecycleProvider)
                  .cancelEmailRecoveryForSameAccount(
                    sourceAccountId: dreamYogaSourceAccountId,
                  )
                  .catchError((_) {}),
            );
          }
          unawaited(
            container
                .read(dreamYogaLifecycleProvider)
                .onSessionConfirmed(
                  currentAccountId: nextId,
                  authEpoch: resolvedEpoch,
                )
                .then<void>((_) {}, onError: (_) {}),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding24,
        padding24,
        padding24,
        padding24 + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          key: const ValueKey('email_link_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.emailLinkTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: padding8),
            Text(
              l10n.emailLinkIntro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacityValue(0.75),
                height: 1.45,
              ),
            ),
            const SizedBox(height: padding16),
            TextField(
              key: const ValueKey('email_link_email_field'),
              controller: _emailController,
              enabled: !_submitting && !_codeSent,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: l10n.emailLinkEmailLabel,
                hintText: l10n.emailLinkEmailHint,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_codeSent) ...[
              const SizedBox(height: padding16),
              if (_statusMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: padding8),
                  child: Text(
                    _statusMessage!,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              TextField(
                key: const ValueKey('email_link_code_field'),
                controller: _codeController,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                maxLength: 8,
                decoration: InputDecoration(
                  labelText: l10n.emailLinkCodeLabel,
                  hintText: l10n.emailLinkCodeHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: padding8),
              Text(
                _error!,
                key: const ValueKey('email_link_error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: padding16),
            SizedBox(
              height: 50,
              child: FilledButton(
                key: const ValueKey('email_link_submit'),
                onPressed: _submitting
                    ? null
                    : (_codeSent ? _confirmCode : _requestCode),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _codeSent
                            ? l10n.emailLinkConfirm
                            : l10n.emailLinkSendCode,
                      ),
              ),
            ),
            if (_codeSent) ...[
              const SizedBox(height: padding8),
              TextButton(
                key: const ValueKey('email_link_change_email'),
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                        _codeSent = false;
                        _codeController.clear();
                        _error = null;
                        _statusMessage = null;
                      }),
                child: Text(l10n.emailLinkChangeEmail),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
