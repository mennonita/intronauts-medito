import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/services/dream_yoga/dream_yoga_native_channels.dart';
import 'package:medito/utils/logger.dart';

/// Mensaje honesto en español mexicano cuando el reconocimiento sin conexión no existe.
const String kDreamYogaOnDeviceSttUnavailableMessage =
    'El dictado sin conexión no está disponible en este dispositivo. Usa el teclado o graba una nota de voz local.';

const String kDreamYogaMicPermissionMessage =
    'Necesitas permitir el acceso al micrófono para usar voz en este dispositivo.';

/// Tamaño máximo de lote exigido por `POST /v1/dream-yoga/entries/verify-ids`.
const int kDreamYogaVerifyIdsBatchLimit = 100;

final RegExp _entryUuidRegex = RegExp(
  r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
);

enum DreamDictationStartStatus { started, unavailable, permissionDenied, error }

@immutable
class DreamDictationStartResult {
  const DreamDictationStartResult._({
    required this.status,
    this.message,
  });

  const DreamDictationStartResult.started()
    : this._(status: DreamDictationStartStatus.started);

  const DreamDictationStartResult.unavailable([
    String message = kDreamYogaOnDeviceSttUnavailableMessage,
  ]) : this._(
         status: DreamDictationStartStatus.unavailable,
         message: message,
       );

  const DreamDictationStartResult.permissionDenied([
    String message = kDreamYogaMicPermissionMessage,
  ]) : this._(
         status: DreamDictationStartStatus.permissionDenied,
         message: message,
       );

  const DreamDictationStartResult.error(String message)
    : this._(status: DreamDictationStartStatus.error, message: message);

  final DreamDictationStartStatus status;
  final String? message;

  bool get isStarted => status == DreamDictationStartStatus.started;
}

/// Instantánea inmutable que amarra toda operación de audio a una sesión verificada.
@immutable
class DreamYogaAudioSession {
  const DreamYogaAudioSession({
    required this.accountId,
    required this.brand,
    required this.authEpoch,
    required this.sessionGeneration,
    required this.isAwaitingMeConfirmation,
  });

  final String accountId;
  final String brand;
  final int authEpoch;
  final int sessionGeneration;
  final bool isAwaitingMeConfirmation;

  bool get isValidForOperations =>
      accountId.trim().isNotEmpty &&
      brand.trim().isNotEmpty &&
      !isAwaitingMeConfirmation;

  bool matches(DreamYogaAudioSession other) =>
      isValidForOperations &&
      other.isValidForOperations &&
      accountId == other.accountId &&
      brand == other.brand &&
      authEpoch == other.authEpoch &&
      sessionGeneration == other.sessionGeneration;
}

@immutable
class DreamAudioReconcileReport {
  const DreamAudioReconcileReport({
    this.suspended = false,
    this.aborted = false,
    this.batchesSent = 0,
    this.deletedIds = const <String>[],
  });

  final bool suspended;
  final bool aborted;
  final int batchesSent;
  final List<String> deletedIds;
}

@immutable
class DreamPostAuthAudioReport {
  const DreamPostAuthAudioReport({
    this.suspended = false,
    this.aborted = false,
    this.migratedIds = const <String>[],
    this.removedMarkers = const <String>[],
    this.purgedRecoveryAccounts = const <String>[],
    this.notificationsCancelled = false,
  });

  final bool suspended;
  final bool aborted;
  final List<String> migratedIds;
  final List<String> removedMarkers;
  final List<String> purgedRecoveryAccounts;
  final bool notificationsCancelled;
}

/// Servicio de captura de voz estrictamente local (dictado on-device + notas `.m4a`
/// en almacenamiento sin respaldo) con mutex global y reconciliación segura por sesión.
class DreamVoiceCaptureService {
  DreamVoiceCaptureService({
    DreamYogaStorageChannel? storageChannel,
    DreamYogaVoiceChannel? voiceChannel,
    DreamAudioRecorder? recorder,
    DateTime Function()? now,
  }) : _storageChannel = storageChannel ?? MethodChannelDreamYogaStorage(),
       _voiceChannel = voiceChannel ?? MethodChannelDreamYogaVoice(),
       _recorder = recorder ?? RecordPluginDreamAudioRecorder(),
       _now = now ?? DateTime.now;

  static const String pendingMigrationsDirName = 'pending_migrations';
  static const String pendingAttachPrefix = 'pending_attach_';

  final DreamYogaStorageChannel _storageChannel;
  final DreamYogaVoiceChannel _voiceChannel;
  final DreamAudioRecorder _recorder;
  final DateTime Function() _now;

  Future<void> _audioOpTail = Future<void>.value();
  String? _cachedNoBackupRoot;
  String? _activeRecordingPath;
  int _dictationGeneration = 0;
  int _recordingGeneration = 0;

  final Set<String> _activeDraftIds = <String>{};
  final Set<String> _savingEntryIds = <String>{};

  Stream<DreamDictationEvent> get dictationEvents => _voiceChannel.events;

  Set<String> get activeDraftIds => Set.unmodifiable(_activeDraftIds);
  Set<String> get savingEntryIds => Set.unmodifiable(_savingEntryIds);

  void registerActiveDraft(String draftId) {
    final trimmed = draftId.trim().toLowerCase();
    if (trimmed.isNotEmpty) _activeDraftIds.add(trimmed);
  }

  void unregisterActiveDraft(String draftId) {
    _activeDraftIds.remove(draftId.trim().toLowerCase());
  }

  void markEntrySaving(String entryId) {
    final trimmed = entryId.trim().toLowerCase();
    if (trimmed.isNotEmpty) _savingEntryIds.add(trimmed);
  }

  void unmarkEntrySaving(String entryId) {
    _savingEntryIds.remove(entryId.trim().toLowerCase());
  }

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final prev = _audioOpTail;
    _audioOpTail = prev.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<String> _noBackupRoot() async {
    final existing = _cachedNoBackupRoot;
    if (existing != null && existing.isNotEmpty) return existing;
    final dirPath = await _storageChannel.getNoBackupAudioDir();
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    await _storageChannel.excludePathFromBackup(dirPath);
    _cachedNoBackupRoot = dirPath;
    return dirPath;
  }

  static String _sanitizeSegment(String raw) =>
      raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  static String markerFileName({
    required String brand,
    required String accountId,
  }) => '${_sanitizeSegment(brand)}__${_sanitizeSegment(accountId)}.json';

  Future<Directory> _accountDir(String accountId) async {
    final root = await _noBackupRoot();
    return Directory('$root${Platform.pathSeparator}${_sanitizeSegment(accountId)}');
  }

  Future<Directory> _pendingMigrationsDir() async {
    final root = await _noBackupRoot();
    return Directory('$root${Platform.pathSeparator}$pendingMigrationsDirName');
  }

  Future<File> _markerFile({
    required String brand,
    required String accountId,
  }) async {
    final dir = await _pendingMigrationsDir();
    return File(
      '${dir.path}${Platform.pathSeparator}${markerFileName(brand: brand, accountId: accountId)}',
    );
  }

  // ---------------------------------------------------------------------------
  // 1) Dictado ESTRICTAMENTE en el dispositivo (nunca nube)
  // ---------------------------------------------------------------------------

  Future<bool> isOnDeviceDictationAvailable({String? locale}) {
    return _voiceChannel.isOnDeviceSttAvailable(locale: locale);
  }

  Future<DreamDictationStartResult> startOnDeviceDictation({
    String? locale,
  }) async {
    final generation = ++_dictationGeneration;
    final available = await _voiceChannel.isOnDeviceSttAvailable(
      locale: locale,
    );
    if (generation != _dictationGeneration) {
      return const DreamDictationStartResult.error('cancelled');
    }
    if (!available) {
      return const DreamDictationStartResult.unavailable();
    }
    try {
      await _voiceChannel.startOnDeviceDictation(locale: locale);
      if (generation != _dictationGeneration) {
        try {
          await _voiceChannel.stopOnDeviceDictation();
        } catch (_) {}
        return const DreamDictationStartResult.error('cancelled');
      }
      return const DreamDictationStartResult.started();
    } on PlatformException catch (e) {
      if (e.code == 'cancelled') {
        return const DreamDictationStartResult.error('cancelled');
      }
      if (e.code == 'on_device_unavailable') {
        return const DreamDictationStartResult.unavailable();
      }
      if (e.code == 'permission_denied') {
        return const DreamDictationStartResult.permissionDenied();
      }
      return DreamDictationStartResult.error(
        e.message ?? kDreamYogaOnDeviceSttUnavailableMessage,
      );
    } on MissingPluginException {
      return const DreamDictationStartResult.unavailable();
    }
  }

  Future<void> stopOnDeviceDictation() {
    _dictationGeneration++;
    return _voiceChannel.stopOnDeviceDictation();
  }

  // ---------------------------------------------------------------------------
  // 2) Notas de voz locales sin respaldo (`<noBackupDir>/<accountId>/<entryId>.m4a`)
  // ---------------------------------------------------------------------------

  Future<String?> startLocalAudioMemo({
    required String accountId,
    required String draftId,
  }) {
    final generation = ++_recordingGeneration;
    return _runSerialized(() async {
      final normalizedAccount = accountId.trim();
      final normalizedDraft = draftId.trim().toLowerCase();
      if (normalizedAccount.isEmpty ||
          normalizedDraft.isEmpty ||
          generation != _recordingGeneration) {
        return null;
      }
      await _stopActiveRecordingUnlocked(invalidateRecording: false);
      if (generation != _recordingGeneration) return null;

      final granted = await _recorder.hasPermission();
      if (!granted || generation != _recordingGeneration) return null;

      final dir = await _accountDir(normalizedAccount);
      if (generation != _recordingGeneration) return null;
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      await _storageChannel.excludePathFromBackup(dir.path);
      if (generation != _recordingGeneration) return null;

      final path = '${dir.path}${Platform.pathSeparator}draft_$normalizedDraft.m4a';
      _activeDraftIds.add(normalizedDraft);
      _activeRecordingPath = path;
      await _recorder.startRecording(outputPath: path);
      if (generation != _recordingGeneration) {
        await _stopActiveRecordingUnlocked(invalidateRecording: false);
        return null;
      }
      return path;
    });
  }

  Future<String?> stopLocalAudioMemo() {
    _recordingGeneration++;
    return _runSerialized(_stopActiveRecordingUnlocked);
  }

  Future<String?> _stopActiveRecordingUnlocked({
    bool invalidateRecording = true,
  }) async {
    _dictationGeneration++;
    if (invalidateRecording) {
      _recordingGeneration++;
    }
    try {
      await _voiceChannel.stopOnDeviceDictation();
    } catch (_) {}
    String? stoppedPath;
    try {
      if (await _recorder.isRecording()) {
        stoppedPath = await _recorder.stopRecording();
      }
    } catch (e) {
      AppLogger.w('DREAM_YOGA', 'Error stopping local audio memo: $e');
    }
    final resolved = stoppedPath ?? _activeRecordingPath;
    _activeRecordingPath = null;
    if (resolved != null && resolved.isNotEmpty) {
      final file = File(resolved);
      if (await file.exists()) {
        await _storageChannel.excludePathFromBackup(resolved);
        return resolved;
      }
    }
    return null;
  }

  Future<void> stopAndFlushActiveRecording() {
    return _runSerialized(() async {
      await _stopActiveRecordingUnlocked();
    });
  }

  Future<bool> hasLocalAudioForAccount(String accountId) async {
    final normalizedAccount = accountId.trim();
    if (normalizedAccount.isEmpty) return false;
    if (_activeRecordingPath != null && _activeRecordingPath!.isNotEmpty) {
      return true;
    }
    try {
      final dir = await _accountDir(normalizedAccount);
      final files = await _listAllM4aFiles(dir);
      return files.isNotEmpty;
    } on MissingPluginException {
      return false;
    }
  }

  /// Persiste de forma durable el vínculo entre un borrador `draft_*.m4a` y el
  /// `entryId` asignado por el servidor para recuperarlo si la app se cierra
  /// antes de renombrarlo (`DY-03`).
  Future<void> recordPendingDraftAttachment({
    required String accountId,
    required String draftPath,
    required String entryId,
  }) async {
    final normalizedAccount = accountId.trim();
    final normalizedEntryId = entryId.trim().toLowerCase();
    if (normalizedAccount.isEmpty ||
        normalizedEntryId.isEmpty ||
        draftPath.trim().isEmpty) {
      return;
    }
    final dir = await _accountDir(normalizedAccount);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final linkFile = File(
      '${dir.path}${Platform.pathSeparator}$pendingAttachPrefix$normalizedEntryId.json',
    );
    linkFile.writeAsStringSync(
      jsonEncode(<String, dynamic>{
        'entryId': normalizedEntryId,
        'draftPath': draftPath,
        'createdAt': _now().toUtc().toIso8601String(),
      }),
      flush: true,
    );
    await _storageChannel.excludePathFromBackup(linkFile.path);
  }

  Future<void> _flushPendingDraftAttachmentsInDir(Directory dir) async {
    if (!dir.existsSync()) return;
    final entities = dir.listSync();
    for (final entity in entities) {
      if (entity is! File) continue;
      final name = _basename(entity.path);
      if (!name.startsWith(pendingAttachPrefix) || !name.endsWith('.json')) {
        continue;
      }
      try {
        final decoded = jsonDecode(entity.readAsStringSync());
        if (decoded is Map<String, dynamic>) {
          final entryId = decoded['entryId']?.toString().trim().toLowerCase() ?? '';
          final draftPath = decoded['draftPath']?.toString().trim() ?? '';
          if (entryId.isNotEmpty && draftPath.isNotEmpty) {
            final src = File(draftPath);
            final dst = File('${dir.path}${Platform.pathSeparator}$entryId.m4a');
            if (src.existsSync() && !dst.existsSync()) {
              await _moveFileSafely(src, dst);
              await _storageChannel.excludePathFromBackup(dst.path);
            }
          }
        }
      } catch (e) {
        AppLogger.w('DREAM_YOGA', 'Ignoring unreadable pending attach link: $e');
      } finally {
        if (entity.existsSync()) {
          entity.deleteSync();
        }
      }
    }
  }

  Future<String?> attachDraftAudioToEntry({
    required String accountId,
    required String draftPath,
    required String entryId,
    String? draftId,
    bool Function()? isSessionValid,
  }) {
    return _runSerialized(() async {
      final normalizedAccount = accountId.trim();
      final normalizedEntryId = entryId.trim().toLowerCase();
      if (normalizedAccount.isEmpty || normalizedEntryId.isEmpty) return null;
      if (isSessionValid != null && !isSessionValid()) return null;

      final source = File(draftPath);
      if (!await source.exists()) return null;

      final dir = await _accountDir(normalizedAccount);
      if (isSessionValid != null && !isSessionValid()) return null;
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      await _storageChannel.excludePathFromBackup(dir.path);
      if (isSessionValid != null && !isSessionValid()) return null;

      final targetPath = '${dir.path}${Platform.pathSeparator}$normalizedEntryId.m4a';
      await _moveFileSafely(source, File(targetPath));
      await _storageChannel.excludePathFromBackup(targetPath);
      final linkFile = File(
        '${dir.path}${Platform.pathSeparator}$pendingAttachPrefix$normalizedEntryId.json',
      );
      if (linkFile.existsSync()) {
        linkFile.deleteSync();
      }
      if (draftId != null) {
        _activeDraftIds.remove(draftId.trim().toLowerCase());
      }
      return targetPath;
    });
  }

  Future<String?> getLocalAudioPath({
    required String accountId,
    required String entryId,
  }) async {
    final normalizedAccount = accountId.trim();
    final normalizedEntryId = entryId.trim().toLowerCase();
    if (normalizedAccount.isEmpty || normalizedEntryId.isEmpty) return null;
    final dir = await _accountDir(normalizedAccount);
    await _flushPendingDraftAttachmentsInDir(dir);
    final file = File('${dir.path}${Platform.pathSeparator}$normalizedEntryId.m4a');
    return await file.exists() ? file.path : null;
  }

  Future<void> deleteAudioForEntry({
    required String accountId,
    required String entryId,
    bool Function()? isSessionValid,
  }) {
    return _runSerialized(() async {
      final normalizedAccount = accountId.trim();
      final normalizedEntryId = entryId.trim().toLowerCase();
      if (normalizedAccount.isEmpty || normalizedEntryId.isEmpty) return;
      if (isSessionValid != null && !isSessionValid()) return;
      final dir = await _accountDir(normalizedAccount);
      final file = File('${dir.path}${Platform.pathSeparator}$normalizedEntryId.m4a');
      if (isSessionValid != null && !isSessionValid()) return;
      if (file.existsSync()) {
        file.deleteSync();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // 3) Marcadores durables de recuperación por cuenta (DY-05B, DY-15)
  // ---------------------------------------------------------------------------

  Future<bool> hasPendingMigrationMarker({
    required String accountId,
    required String brand,
  }) async {
    if (accountId.trim().isEmpty || brand.trim().isEmpty) return false;
    final marker = await _markerFile(brand: brand, accountId: accountId);
    return marker.exists();
  }

  Future<void> prepareAccountRecoveryMigration({
    required String accountId,
    required String brand,
  }) {
    return _runSerialized(() async {
      final normalizedAccount = accountId.trim();
      final normalizedBrand = brand.trim();
      if (normalizedAccount.isEmpty || normalizedBrand.isEmpty) return;

      await _stopActiveRecordingUnlocked();

      final migrationsDir = await _pendingMigrationsDir();
      if (!await migrationsDir.exists()) {
        await migrationsDir.create(recursive: true);
      }
      await _storageChannel.excludePathFromBackup(migrationsDir.path);

      final target = await _markerFile(
        brand: normalizedBrand,
        accountId: normalizedAccount,
      );
      final tmp = File('${target.path}.tmp');
      final payload = utf8.encode(
        jsonEncode({
          'brand': normalizedBrand,
          'sourceAccountId': normalizedAccount,
          'createdAt': _now().toUtc().toIso8601String(),
        }),
      );

      final raf = await tmp.open(mode: FileMode.write);
      try {
        await raf.writeFrom(payload);
        await raf.flush();
      } finally {
        await raf.close();
      }
      await tmp.rename(target.path);
      await _storageChannel.excludePathFromBackup(target.path);
    });
  }

  Future<void> cancelPendingMigrationForSameAccount({
    required String accountId,
    required String brand,
  }) {
    return _runSerialized(() async {
      if (accountId.trim().isEmpty || brand.trim().isEmpty) return;
      final marker = await _markerFile(brand: brand, accountId: accountId);
      if (await marker.exists()) {
        await marker.delete();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // 4) Reconciliación anclada a sesión y en lotes <= 100 (DY-05A, DY-20)
  // ---------------------------------------------------------------------------

  Future<DreamAudioReconcileReport> reconcileOrphanedAudio({
    required DreamYogaAudioSession Function() readSession,
    required Future<DreamYogaVerifyIdsResult> Function(List<String> ids)
    verifyEntryIds,
  }) {
    return _runSerialized(() async {
      final startSession = readSession();
      if (!startSession.isValidForOperations) {
        return const DreamAudioReconcileReport(suspended: true);
      }

      if (await hasPendingMigrationMarker(
        accountId: startSession.accountId,
        brand: startSession.brand,
      )) {
        return const DreamAudioReconcileReport(suspended: true);
      }

      final dir = await _accountDir(startSession.accountId);
      if (!await dir.exists()) {
        return const DreamAudioReconcileReport();
      }
      await _flushPendingDraftAttachmentsInDir(dir);
      if (!startSession.matches(readSession())) {
        return const DreamAudioReconcileReport(aborted: true);
      }

      final candidateIds = await _scanUuidAudioIds(dir);
      final filtered = candidateIds
          .where(
            (id) =>
                !_activeDraftIds.contains(id) && !_savingEntryIds.contains(id),
          )
          .toList();
      if (filtered.isEmpty) {
        return const DreamAudioReconcileReport();
      }

      final deletedIds = <String>[];
      var batchesSent = 0;

      for (
        var offset = 0;
        offset < filtered.length;
        offset += kDreamYogaVerifyIdsBatchLimit
      ) {
        final end = offset + kDreamYogaVerifyIdsBatchLimit < filtered.length
            ? offset + kDreamYogaVerifyIdsBatchLimit
            : filtered.length;
        final batch = filtered
            .sublist(offset, end)
            .where(
              (id) =>
                  !_activeDraftIds.contains(id) &&
                  !_savingEntryIds.contains(id),
            )
            .toList();
        if (batch.isEmpty) continue;

        // Verificar identidad de sesión ANTES del lote.
        if (!startSession.matches(readSession()) ||
            await hasPendingMigrationMarker(
              accountId: startSession.accountId,
              brand: startSession.brand,
            )) {
          return DreamAudioReconcileReport(
            aborted: true,
            batchesSent: batchesSent,
            deletedIds: deletedIds,
          );
        }

        DreamYogaVerifyIdsResult result;
        try {
          batchesSent++;
          result = await verifyEntryIds(batch);
        } catch (e) {
          AppLogger.w(
            'DREAM_YOGA',
            'Aborted audio reconciliation batch without deletions: $e',
          );
          return DreamAudioReconcileReport(
            aborted: true,
            batchesSent: batchesSent,
            deletedIds: deletedIds,
          );
        }

        // Verificar identidad de sesión DESPUÉS del lote y antes de cada borrado.
        final hasMarkerAfterBatch = await hasPendingMigrationMarker(
          accountId: startSession.accountId,
          brand: startSession.brand,
        );
        if (hasMarkerAfterBatch || !startSession.matches(readSession())) {
          return DreamAudioReconcileReport(
            aborted: true,
            batchesSent: batchesSent,
            deletedIds: deletedIds,
          );
        }

        final batchSet = batch.toSet();
        for (final missingId in result.missingIds) {
          final normalized = missingId.trim().toLowerCase();
          if (!batchSet.contains(normalized)) continue;
          if (_activeDraftIds.contains(normalized) ||
              _savingEntryIds.contains(normalized)) {
            continue;
          }
          final hasMarkerBeforeFile = await hasPendingMigrationMarker(
            accountId: startSession.accountId,
            brand: startSession.brand,
          );
          if (hasMarkerBeforeFile || !startSession.matches(readSession())) {
            return DreamAudioReconcileReport(
              aborted: true,
              batchesSent: batchesSent,
              deletedIds: deletedIds,
            );
          }
          final file = File('${dir.path}${Platform.pathSeparator}$normalized.m4a');
          if (file.existsSync()) {
            file.deleteSync();
            deletedIds.add(normalized);
          }
        }
      }

      return DreamAudioReconcileReport(
        batchesSent: batchesSent,
        deletedIds: deletedIds,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // 5) Migración post-autenticación y limpieza tras borrado web (DY-05B, DY-15, DY-21)
  // ---------------------------------------------------------------------------

  Future<DreamPostAuthAudioReport> reconcilePostAuthAudio({
    required DreamYogaAudioSession Function() readSession,
    required Future<DreamYogaVerifyIdsResult> Function(List<String> ids)
    verifyEntryIds,
    required bool cameFromSessionRecovery,
    String? lastConfirmedAccountId,
    Future<void> Function()? cancelDreamYogaNotifications,
  }) {
    return _runSerialized(() async {
      final startSession = readSession();
      if (!startSession.isValidForOperations) {
        return const DreamPostAuthAudioReport(suspended: true);
      }

      final currentAccountId = startSession.accountId;
      final currentBrand = startSession.brand;
      final sanitizedBrand = _sanitizeSegment(currentBrand);
      final sanitizedCurrentAccount = _sanitizeSegment(currentAccountId);

      final migratedIds = <String>[];
      final removedMarkers = <String>[];
      final purgedRecoveryAccounts = <String>[];
      var notificationsCancelled = false;
      var aborted = false;

      // Paso 1: procesar marcadores de migración pendientes de la marca actual.
      final migrationsDir = await _pendingMigrationsDir();
      final pendingSourceDirsForBrand = <String>{};

      if (await migrationsDir.exists()) {
        final entries = await migrationsDir.list().toList();
        for (final entity in entries) {
          if (entity is! File || !entity.path.endsWith('.json')) continue;
          final fileName = entity.uri.pathSegments.last;
          final prefix = '${sanitizedBrand}__';
          if (!fileName.startsWith(prefix)) continue;

          String? sourceAccountId;
          try {
            final decoded = jsonDecode(await entity.readAsString());
            if (decoded is Map<String, dynamic>) {
              if (decoded['brand']?.toString() != currentBrand) continue;
              sourceAccountId = decoded['sourceAccountId']?.toString().trim();
            }
          } catch (_) {
            // Marcador dañado: derivar sourceAccountId del nombre del archivo.
            sourceAccountId = fileName.substring(
              prefix.length,
              fileName.length - '.json'.length,
            );
          }

          if (sourceAccountId == null || sourceAccountId.isEmpty) continue;
          pendingSourceDirsForBrand.add(_sanitizeSegment(sourceAccountId));

          if (sourceAccountId == currentAccountId) {
            // Misma cuenta: no corresponde migrar entre directorios.
            continue;
          }

          final sourceDir = await _accountDir(sourceAccountId);
          if (!await sourceDir.exists()) {
            await entity.delete();
            removedMarkers.add(sourceAccountId);
            continue;
          }
          await _flushPendingDraftAttachmentsInDir(sourceDir);
          if (!startSession.matches(readSession())) {
            aborted = true;
            break;
          }

          final candidateIds = await _scanUuidAudioIds(sourceDir);
          if (candidateIds.isEmpty) {
            final remainingAudio = await _listAllM4aFiles(sourceDir);
            if (remainingAudio.isEmpty) {
              await _deleteDirectoryIfExists(sourceDir);
              await entity.delete();
              removedMarkers.add(sourceAccountId);
            }
            continue;
          }

          final targetDir = await _accountDir(currentAccountId);
          var markerAborted = false;

          for (
            var offset = 0;
            offset < candidateIds.length;
            offset += kDreamYogaVerifyIdsBatchLimit
          ) {
            final end =
                offset + kDreamYogaVerifyIdsBatchLimit < candidateIds.length
                ? offset + kDreamYogaVerifyIdsBatchLimit
                : candidateIds.length;
            final batch = candidateIds.sublist(offset, end);

            // Revalidar sesión ANTES del lote.
            if (!startSession.matches(readSession())) {
              markerAborted = true;
              aborted = true;
              break;
            }

            DreamYogaVerifyIdsResult result;
            try {
              result = await verifyEntryIds(batch);
            } catch (e) {
              AppLogger.w(
                'DREAM_YOGA',
                'Post-auth audio migration paused for retry: $e',
              );
              markerAborted = true;
              aborted = true;
              break;
            }

            // Revalidar sesión DESPUÉS del lote antes de mover archivos.
            if (!startSession.matches(readSession())) {
              markerAborted = true;
              aborted = true;
              break;
            }

            if (result.ownedIds.isNotEmpty) {
              if (!await targetDir.exists()) {
                await targetDir.create(recursive: true);
              }
              await _storageChannel.excludePathFromBackup(targetDir.path);
            }

            final batchSet = batch.toSet();
            for (final ownedId in result.ownedIds) {
              if (!startSession.matches(readSession())) {
                markerAborted = true;
                aborted = true;
                break;
              }
              final normalized = ownedId.trim().toLowerCase();
              if (!batchSet.contains(normalized)) continue;
              final srcFile = File(
                '${sourceDir.path}${Platform.pathSeparator}$normalized.m4a',
              );
              if (!srcFile.existsSync()) continue;
              final dstFile = File(
                '${targetDir.path}${Platform.pathSeparator}$normalized.m4a',
              );
              // Revalidación final síncrona justo antes de mover el archivo en disco.
              if (!startSession.matches(readSession())) {
                markerAborted = true;
                aborted = true;
                break;
              }
              await _moveFileSafely(srcFile, dstFile);
              await _storageChannel.excludePathFromBackup(dstFile.path);
              migratedIds.add(normalized);
            }
            if (markerAborted) break;
          }

          if (!markerAborted && startSession.matches(readSession())) {
            final remainingM4a = await _listAllM4aFiles(sourceDir);
            if (!startSession.matches(readSession())) {
              aborted = true;
              break;
            }
            if (remainingM4a.isEmpty) {
              await _deleteDirectoryIfExists(sourceDir);
              if (entity.existsSync()) {
                entity.deleteSync();
              }
              removedMarkers.add(sourceAccountId);
            }
          }
        }
      }

      // Paso 2 (DY-21): si venimos de recoverSession (p. ej. borrado desde portal web
      // que creó una cuenta nueva de dispositivo) y existe un directorio de otra cuenta
      // SIN marcador de migración pendiente, purgarlo y cancelar avisos 7400..7499.
      if (cameFromSessionRecovery && startSession.matches(readSession())) {
        final rootDir = Directory(await _noBackupRoot());
        if (await rootDir.exists()) {
          final children = await rootDir.list().toList();
          for (final child in children) {
            if (child is! Directory) continue;
            final dirName = _basename(child.path);
            if (dirName == pendingMigrationsDirName ||
                dirName == sanitizedCurrentAccount) {
              continue;
            }
            if (pendingSourceDirsForBrand.contains(dirName)) {
              continue;
            }
            if (!startSession.matches(readSession())) {
              aborted = true;
              break;
            }
            if (child.existsSync()) {
              child.deleteSync(recursive: true);
              purgedRecoveryAccounts.add(dirName);
            }
          }
        }

        final previousSwitched =
            lastConfirmedAccountId != null &&
            lastConfirmedAccountId.trim().isNotEmpty &&
            lastConfirmedAccountId.trim() != currentAccountId &&
            !pendingSourceDirsForBrand.contains(
              _sanitizeSegment(lastConfirmedAccountId),
            );

        if ((purgedRecoveryAccounts.isNotEmpty || previousSwitched) &&
            startSession.matches(readSession()) &&
            cancelDreamYogaNotifications != null) {
          await cancelDreamYogaNotifications();
          notificationsCancelled = true;
        }
      }

      return DreamPostAuthAudioReport(
        aborted: aborted,
        migratedIds: migratedIds,
        removedMarkers: removedMarkers,
        purgedRecoveryAccounts: purgedRecoveryAccounts,
        notificationsCancelled: notificationsCancelled,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // 6) Limpieza por cuenta o total (signOut / deleteAccount / forceLogout)
  // ---------------------------------------------------------------------------

  Future<void> wipeForAccount(String accountId, {String? brand}) {
    return _runSerialized(() async {
      await _stopActiveRecordingUnlocked();
      final normalized = accountId.trim();
      if (normalized.isEmpty) return;

      final dir = await _accountDir(normalized);
      await _deleteDirectoryIfExists(dir);

      final migrationsDir = await _pendingMigrationsDir();
      if (await migrationsDir.exists()) {
        if (brand != null && brand.trim().isNotEmpty) {
          final marker = await _markerFile(
            brand: brand,
            accountId: normalized,
          );
          if (await marker.exists()) await marker.delete();
        } else {
          final suffix = '__${_sanitizeSegment(normalized)}.json';
          await for (final entity in migrationsDir.list()) {
            if (entity is File && entity.path.endsWith(suffix)) {
              await entity.delete();
            }
          }
        }
      }
    });
  }

  Future<void> wipeAll() {
    return _runSerialized(() async {
      await _stopActiveRecordingUnlocked();
      _activeDraftIds.clear();
      _savingEntryIds.clear();
      final root = Directory(await _noBackupRoot());
      if (!await root.exists()) return;
      await for (final entity in root.list()) {
        try {
          await entity.delete(recursive: true);
        } catch (e) {
          AppLogger.w('DREAM_YOGA', 'Could not delete local audio entry: $e');
        }
      }
    });
  }

  Future<void> dispose() async {
    await stopAndFlushActiveRecording();
    _voiceChannel.dispose();
    await _recorder.dispose();
  }

  // ---------------------------------------------------------------------------
  // Helpers privados
  // ---------------------------------------------------------------------------

  static String _basename(String path) {
    final normalized = path.endsWith(Platform.pathSeparator)
        ? path.substring(0, path.length - 1)
        : path;
    final idx = normalized.lastIndexOf(Platform.pathSeparator);
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  Future<List<File>> _listAllM4aFiles(Directory dir) async {
    if (!await dir.exists()) return const [];
    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.m4a')) {
        files.add(entity);
      }
    }
    return files;
  }

  Future<List<String>> _scanUuidAudioIds(Directory dir) async {
    final files = await _listAllM4aFiles(dir);
    final ids = <String>[];
    for (final file in files) {
      final name = _basename(file.path);
      final stem = name.substring(0, name.length - 4).toLowerCase();
      if (_entryUuidRegex.hasMatch(stem)) {
        ids.add(stem);
      }
    }
    ids.sort();
    return ids;
  }

  Future<void> _moveFileSafely(File source, File destination) async {
    try {
      await source.rename(destination.path);
    } on FileSystemException {
      await source.copy(destination.path);
      await source.delete();
    }
  }

  Future<void> _deleteDirectoryIfExists(Directory dir) async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
