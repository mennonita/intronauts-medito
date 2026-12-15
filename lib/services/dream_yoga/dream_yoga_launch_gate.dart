import 'package:flutter/foundation.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/utils/logger.dart';

enum DreamYogaTapDenialReason {
  malformedPayload,
  unauthenticated,
  brandMismatch,
  accountMismatch,
  expired,
  featureDisabled,
  wbtbRevoked,
  sessionChanged,
  networkError,
}

@immutable
class DreamYogaTapDecision {
  const DreamYogaTapDecision._({
    required this.allowed,
    this.kind,
    this.practiceDate,
    this.denialReason,
  });

  const DreamYogaTapDecision.allowed({
    required DreamYogaNotificationKind kind,
    required String practiceDate,
  }) : this._(allowed: true, kind: kind, practiceDate: practiceDate);

  const DreamYogaTapDecision.denied(DreamYogaTapDenialReason reason)
    : this._(allowed: false, denialReason: reason);

  final bool allowed;
  final DreamYogaNotificationKind? kind;
  final String? practiceDate;
  final DreamYogaTapDenialReason? denialReason;
}

/// Compuerta obligatoria de verificación en vivo para toques cálidos y fríos de
/// notificaciones locales de Yoga de los Sueños (`DY-09`, `DY-17`, `DY-20`).
class DreamYogaLaunchGate {
  DreamYogaLaunchGate({
    required Future<void> Function() waitForSessionReady,
    required String Function() readCurrentBrand,
    required String Function() readCurrentAccountId,
    required int Function() readAuthEpoch,
    required Future<CommunityFeatures> Function() fetchLiveFeatures,
    required Future<DreamYogaConfig> Function() fetchLiveConfig,
    required Future<DreamYogaUserSettings> Function() fetchLiveSettings,
    required Future<DreamYogaNightSession?> Function(String practiceDate)
    fetchLiveNightSession,
    required Future<void> Function() cancelWbtbNotification,
    required Future<void> Function() cancelAllDreamYogaNotifications,
    DateTime Function()? now,
    Future<void> Function(DreamYogaNotificationPayload payload)?
    onAuthorizedNavigate,
  }) : _waitForSessionReady = waitForSessionReady,
       _readCurrentBrand = readCurrentBrand,
       _readCurrentAccountId = readCurrentAccountId,
       _readAuthEpoch = readAuthEpoch,
       _fetchLiveFeatures = fetchLiveFeatures,
       _fetchLiveConfig = fetchLiveConfig,
       _fetchLiveSettings = fetchLiveSettings,
       _fetchLiveNightSession = fetchLiveNightSession,
       _cancelWbtbNotification = cancelWbtbNotification,
       _cancelAllDreamYogaNotifications = cancelAllDreamYogaNotifications,
       _now = now ?? DateTime.now,
       _onAuthorizedNavigate = onAuthorizedNavigate;

  final Future<void> Function() _waitForSessionReady;
  final String Function() _readCurrentBrand;
  final String Function() _readCurrentAccountId;
  final int Function() _readAuthEpoch;
  final Future<CommunityFeatures> Function() _fetchLiveFeatures;
  final Future<DreamYogaConfig> Function() _fetchLiveConfig;
  final Future<DreamYogaUserSettings> Function() _fetchLiveSettings;
  final Future<DreamYogaNightSession?> Function(String practiceDate)
  _fetchLiveNightSession;
  final Future<void> Function() _cancelWbtbNotification;
  final Future<void> Function() _cancelAllDreamYogaNotifications;
  final DateTime Function() _now;
  final Future<void> Function(DreamYogaNotificationPayload payload)?
  _onAuthorizedNavigate;

  Future<DreamYogaTapDecision> handleRawPayload(String? rawPayload) async {
    final parsed = DreamYogaNotificationPayload.tryParse(rawPayload);
    if (parsed == null) {
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.malformedPayload,
      );
    }
    return handleTap(parsed);
  }

  Future<DreamYogaTapDecision> handleTap(
    DreamYogaNotificationPayload payload,
  ) async {
    // DY-20: espera a que `/me` confirme la cuenta si `authEpoch` acaba de cambiar.
    await _waitForSessionReady();

    final startEpoch = _readAuthEpoch();
    final currentBrand = _readCurrentBrand().trim();
    final currentAccountId = _readCurrentAccountId().trim();

    if (currentAccountId.isEmpty) {
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.unauthenticated,
      );
    }

    if (payload.brand != currentBrand) {
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.brandMismatch,
      );
    }

    if (payload.accountId != currentAccountId) {
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.accountMismatch,
      );
    }

    if (_now().toUtc().isAfter(payload.expiresAt.toUtc())) {
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.expired,
      );
    }

    CommunityFeatures liveFeatures;
    try {
      liveFeatures = await _fetchLiveFeatures();
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Live features check failed on tap: $e');
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.networkError,
      );
    }

    if (_readAuthEpoch() != startEpoch ||
        _readCurrentAccountId().trim() != currentAccountId) {
      if (payload.kind == DreamYogaNotificationKind.wbtb) {
        await _cancelWbtbNotification();
      }
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.sessionChanged,
      );
    }

    if (!liveFeatures.dreamYoga) {
      await _cancelAllDreamYogaNotifications();
      return const DreamYogaTapDecision.denied(
        DreamYogaTapDenialReason.featureDisabled,
      );
    }

    if (payload.kind == DreamYogaNotificationKind.wbtb) {
      DreamYogaConfig liveConfig;
      DreamYogaUserSettings liveSettings;
      DreamYogaNightSession? liveNightSession;
      try {
        // Siempre lecturas en vivo (nunca caché) para confirmar vigencia de WBTB.
        liveConfig = await _fetchLiveConfig();
        liveSettings = await _fetchLiveSettings();
        liveNightSession = await _fetchLiveNightSession(payload.practiceDate);
      } catch (e) {
        AppLogger.w('DREAM_YOGA', 'Live WBTB verification failed on tap: $e');
        await _cancelWbtbNotification();
        return const DreamYogaTapDecision.denied(
          DreamYogaTapDenialReason.networkError,
        );
      }

      if (_readAuthEpoch() != startEpoch ||
          _readCurrentAccountId().trim() != currentAccountId) {
        await _cancelWbtbNotification();
        return const DreamYogaTapDecision.denied(
          DreamYogaTapDenialReason.sessionChanged,
        );
      }

      if (_now().toUtc().isAfter(payload.expiresAt.toUtc())) {
        await _cancelWbtbNotification();
        return const DreamYogaTapDecision.denied(
          DreamYogaTapDenialReason.expired,
        );
      }

      final wbtbStillAuthorized =
          liveConfig.wbtbEnabled &&
          liveSettings.wbtbOptIn &&
          liveSettings.wbtbSafetyAcknowledgedAt != null &&
          liveNightSession != null &&
          liveNightSession.wbtbPlanned;
      if (!wbtbStillAuthorized) {
        await _cancelWbtbNotification();
        return const DreamYogaTapDecision.denied(
          DreamYogaTapDenialReason.wbtbRevoked,
        );
      }
    }

    await _onAuthorizedNavigate?.call(payload);
    return DreamYogaTapDecision.allowed(
      kind: payload.kind,
      practiceDate: payload.practiceDate,
    );
  }
}
