import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/services/dream_yoga/dream_voice_capture_service.dart';
import 'package:medito/services/dream_yoga/dream_yoga_native_channels.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';
import 'package:uuid/uuid.dart';

/// Abre la hoja de captura al despertar en modo ultra-oscuro sin destello blanco.
Future<DreamYogaEntry?> showDreamCaptureSheet(
  BuildContext context, {
  DreamYogaEntry? existing,
  bool ultraDark = true,
}) {
  return showModalBottomSheet<DreamYogaEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ultraDark ? DreamYogaColors.background : null,
    barrierColor: ultraDark ? const Color(0xD9000000) : null,
    builder: (_) => DreamCaptureSheet(existing: existing),
  );
}

/// Hoja de registro de sueño al despertar con dictado local estricto, nota de
/// voz sin respaldo, 4 categorías de signos oníricos (LaBerge) y etapas (Wallace).
class DreamCaptureSheet extends ConsumerStatefulWidget {
  const DreamCaptureSheet({super.key, this.existing});

  final DreamYogaEntry? existing;

  @override
  ConsumerState<DreamCaptureSheet> createState() => _DreamCaptureSheetState();
}

class _DreamCaptureSheetState extends ConsumerState<DreamCaptureSheet> {
  late final DreamVoiceCaptureService _voiceService;
  late final String _draftId;
  late final String _dreamDate;

  late final TextEditingController _titleController;
  late final TextEditingController _narrativeController;
  late final TextEditingController _signInputController;

  late DreamRecallLevel _recallLevel;
  late DreamLucidityLevel _lucidityLevel;
  late DreamPracticeStage _practiceStage;
  late List<DreamSign> _dreamSigns;
  DreamSignCategory _selectedSignCategory = DreamSignCategory.innerAwareness;

  late bool _nightRitualCompleted;
  late bool _mildIntentionUsed;
  late bool _wbtbUsed;

  bool? _sttAvailable;
  bool _isDictating = false;
  bool _isStartingDictation = false;
  int _dictationRequestSeq = 0;
  bool _usedDictation = false;
  String _dictationBaseText = '';
  String? _voiceFeedbackMessage;
  StreamSubscription<DreamDictationEvent>? _dictationSub;

  bool _isRecordingAudio = false;
  bool _isStartingRecording = false;
  int _recordingRequestSeq = 0;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;
  String? _draftAudioPath;
  String? _existingAudioPath;
  bool _removeExistingAudio = false;

  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;
  bool _isPlayingAudio = false;

  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  bool get _hasAttachedAudio =>
      (_draftAudioPath != null && _draftAudioPath!.isNotEmpty) ||
      (_existingAudioPath != null && !_removeExistingAudio);

  String? get _playableAudioPath =>
      _draftAudioPath ?? (_removeExistingAudio ? null : _existingAudioPath);

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _voiceService = ref.read(dreamVoiceCaptureServiceProvider);
    _draftId = existing?.id ?? const Uuid().v4();
    _voiceService.registerActiveDraft(_draftId);

    final now = ref.read(dreamYogaClockProvider)();
    _dreamDate = existing?.dreamDate ?? dreamYogaFormatLocalDate(now);
    _recallLevel = existing?.recallLevel ?? DreamRecallLevel.partial;
    _lucidityLevel = existing?.lucidityLevel ?? DreamLucidityLevel.nonLucid;
    _practiceStage = existing?.practiceStage ?? DreamPracticeStage.recall;
    _dreamSigns = List<DreamSign>.from(existing?.dreamSigns ?? const []);
    _nightRitualCompleted = existing?.nightRitualCompleted ?? false;
    _mildIntentionUsed = existing?.mildIntentionUsed ?? false;
    _wbtbUsed = existing?.wbtbUsed ?? false;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _narrativeController = TextEditingController(
      text: existing?.narrative ?? '',
    );
    _signInputController = TextEditingController();

    _dictationSub = _voiceService.dictationEvents.listen(_onDictationEvent);
    unawaited(_checkVoiceAvailability());
    // DY-04: busca siempre el archivo local por entryId (incluso si otro equipo
    // editó el texto sin poseer el archivo local).
    if (existing != null) {
      unawaited(_loadExistingAudioPath(existing.id));
    }
  }

  @override
  void dispose() {
    _dictationRequestSeq++;
    _recordingRequestSeq++;
    _recordingTimer?.cancel();
    unawaited(_dictationSub?.cancel());
    unawaited(_playerStateSub?.cancel());
    if (_isDictating || _isStartingDictation) {
      unawaited(_voiceService.stopOnDeviceDictation());
    }
    if (_isRecordingAudio || _isStartingRecording) {
      unawaited(_voiceService.stopLocalAudioMemo());
    }
    unawaited(_audioPlayer?.dispose());
    _voiceService.unregisterActiveDraft(_draftId);
    _titleController.dispose();
    _narrativeController.dispose();
    _signInputController.dispose();
    super.dispose();
  }

  Future<void> _checkVoiceAvailability() async {
    final available = await _voiceService.isOnDeviceDictationAvailable(
      locale: 'es-MX',
    );
    if (mounted) {
      setState(() => _sttAvailable = available);
    }
  }

  Future<void> _loadExistingAudioPath(String entryId) async {
    final accountId = ref
        .read(dreamYogaSessionGuardProvider)
        .confirmedAccountId;
    if (accountId.isEmpty) return;
    final path = await _voiceService.getLocalAudioPath(
      accountId: accountId,
      entryId: entryId,
    );
    if (mounted && path != null) {
      setState(() => _existingAudioPath = path);
    }
  }

  void _onDictationEvent(DreamDictationEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case DreamDictationEventType.transcript:
        final chunk = event.text?.trim() ?? '';
        if (chunk.isNotEmpty) {
          final prefix = _dictationBaseText.trim();
          final combined = prefix.isEmpty ? chunk : '$prefix $chunk';
          _narrativeController.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
          if (event.isFinal) {
            _dictationBaseText = combined;
          }
          setState(() => _usedDictation = true);
        }
      case DreamDictationEventType.error:
        setState(() {
          _isDictating = false;
          _voiceFeedbackMessage = event.errorMessage;
        });
      case DreamDictationEventType.done:
        setState(() => _isDictating = false);
    }
  }

  Future<void> _toggleDictation() async {
    final l10n = AppLocalizations.of(context)!;
    final localeCode = Localizations.localeOf(context).languageCode;
    if (_isDictating || _isStartingDictation) {
      _dictationRequestSeq++;
      _isStartingDictation = false;
      await _voiceService.stopOnDeviceDictation();
      if (mounted) setState(() => _isDictating = false);
      return;
    }

    if (_isRecordingAudio) {
      await _toggleAudioRecording();
    }
    if (!mounted) return;

    final guard = ref.read(dreamYogaSessionGuardProvider);
    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;

    _dictationBaseText = _narrativeController.text;
    final sttLocale = localeCode == 'es' ? 'es-MX' : 'en-US';
    final reqSeq = ++_dictationRequestSeq;
    _isStartingDictation = true;

    DreamDictationStartResult result;
    try {
      result = await _voiceService.startOnDeviceDictation(locale: sttLocale);
    } finally {
      if (reqSeq == _dictationRequestSeq) {
        _isStartingDictation = false;
      }
    }

    final sessionChanged =
        guard.isAwaitingMeConfirmation ||
        guard.confirmedAccountId != startAccountId ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen;
    if (!mounted || reqSeq != _dictationRequestSeq || sessionChanged) {
      if (result.status == DreamDictationStartStatus.started) {
        unawaited(_voiceService.stopOnDeviceDictation());
      }
      return;
    }

    switch (result.status) {
      case DreamDictationStartStatus.started:
        setState(() {
          _isDictating = true;
          _usedDictation = true;
          _voiceFeedbackMessage = null;
        });
      case DreamDictationStartStatus.unavailable:
        setState(() {
          _sttAvailable = false;
          _isDictating = false;
          _voiceFeedbackMessage = l10n.dreamYogaSttUnavailableNotice;
        });
      case DreamDictationStartStatus.permissionDenied:
        setState(() {
          _isDictating = false;
          _voiceFeedbackMessage = l10n.dreamYogaMicPermissionDenied;
        });
      case DreamDictationStartStatus.error:
        setState(() {
          _isDictating = false;
          _voiceFeedbackMessage =
              result.message ?? l10n.dreamYogaSttUnavailableNotice;
        });
    }
  }

  Future<void> _toggleAudioRecording() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isRecordingAudio || _isStartingRecording) {
      _recordingRequestSeq++;
      _isStartingRecording = false;
      _recordingTimer?.cancel();
      final recordedPath = await _voiceService.stopLocalAudioMemo();
      if (!mounted) return;
      setState(() {
        _isRecordingAudio = false;
        if (recordedPath != null && recordedPath.isNotEmpty) {
          _draftAudioPath = recordedPath;
          _removeExistingAudio = false;
        }
      });
      return;
    }

    if (_isDictating || _isStartingDictation) {
      _dictationRequestSeq++;
      _isStartingDictation = false;
      await _voiceService.stopOnDeviceDictation();
      if (mounted) setState(() => _isDictating = false);
    }

    final guard = ref.read(dreamYogaSessionGuardProvider);
    final accountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    if (guard.isAwaitingMeConfirmation || accountId.isEmpty) {
      setState(() => _voiceFeedbackMessage = l10n.dreamYogaSessionSyncing);
      return;
    }

    final reqSeq = ++_recordingRequestSeq;
    _isStartingRecording = true;
    String? startedPath;
    try {
      startedPath = await _voiceService.startLocalAudioMemo(
        accountId: accountId,
        draftId: _draftId,
      );
    } finally {
      if (reqSeq == _recordingRequestSeq) {
        _isStartingRecording = false;
      }
    }

    final sessionChanged =
        guard.isAwaitingMeConfirmation ||
        guard.confirmedAccountId != accountId ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen;
    if (!mounted || reqSeq != _recordingRequestSeq || sessionChanged) {
      if (startedPath != null && startedPath.isNotEmpty) {
        unawaited(_voiceService.stopLocalAudioMemo());
      }
      return;
    }
    if (startedPath == null) {
      setState(() => _voiceFeedbackMessage = l10n.dreamYogaMicPermissionDenied);
      return;
    }

    _recordingTimer?.cancel();
    setState(() {
      _isRecordingAudio = true;
      _recordingSeconds = 0;
      _voiceFeedbackMessage = null;
    });
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _recordingSeconds++);
      }
    });
  }

  Future<void> _togglePlayback() async {
    final path = _playableAudioPath;
    if (path == null || path.isEmpty) return;
    try {
      final player = _audioPlayer ??= AudioPlayer();
      _playerStateSub ??= player.playerStateStream.listen((state) {
        if (!mounted) return;
        final finished = state.processingState == ProcessingState.completed;
        setState(() {
          _isPlayingAudio = state.playing && !finished;
        });
      });

      if (_isPlayingAudio) {
        await player.pause();
      } else {
        await player.setFilePath(path);
        await player.play();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isPlayingAudio = false);
      }
    }
  }

  Future<void> _removeAudio() async {
    await _audioPlayer?.stop();
    final draft = _draftAudioPath;
    if (draft != null && draft.isNotEmpty) {
      try {
        final file = File(draft);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _draftAudioPath = null;
      _removeExistingAudio = _existingAudioPath != null;
      _isPlayingAudio = false;
    });
  }

  void _addDreamSign(DreamSignCategory category, String rawLabel) {
    final trimmed = rawLabel.trim();
    if (trimmed.isEmpty) return;
    final created = DreamSign.create(category: category, label: trimmed);
    final alreadyExists = _dreamSigns.any(
      (s) => s.category == created.category && s.slug == created.slug,
    );
    if (alreadyExists) {
      _signInputController.clear();
      return;
    }
    setState(() {
      _dreamSigns = [..._dreamSigns, created];
      _signInputController.clear();
    });
  }

  void _removeDreamSign(DreamSign target) {
    setState(() {
      _dreamSigns = _dreamSigns
          .where((s) => !(s.category == target.category && s.slug == target.slug))
          .toList();
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final guard = ref.read(dreamYogaSessionGuardProvider);
    if (guard.isAwaitingMeConfirmation) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.dreamYogaSessionSyncing)),
      );
      return;
    }

    final startAccountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;

    if (_isDictating || _isStartingDictation) {
      _dictationRequestSeq++;
      _isStartingDictation = false;
      await _voiceService.stopOnDeviceDictation();
      if (mounted) setState(() => _isDictating = false);
    }
    if (_isRecordingAudio || _isStartingRecording) {
      await _toggleAudioRecording();
    }

    setState(() => _saving = true);
    try {
      final trimmedTitle = _titleController.text.trim();
      final trimmedNarrative = _narrativeController.text.trim();
      // DY-04: al editar solo texto desde otro dispositivo que no posee el
      // archivo local, conserva `existing.hasLocalAudio` salvo borrado explícito.
      final hasAudio = _removeExistingAudio
          ? false
          : (_hasAttachedAudio ||
              (_isEditing && (widget.existing?.hasLocalAudio ?? false)));
      final captureMode = _hasAttachedAudio
          ? DreamCaptureMode.audioLocal
          : _usedDictation
          ? DreamCaptureMode.voiceDictation
          : (widget.existing?.captureMode ?? DreamCaptureMode.text);

      final notifier = ref.read(dreamYogaEntriesProvider.notifier);
      final DreamYogaEntry saved;
      if (_isEditing) {
        final existing = widget.existing!;
        saved = await notifier.updateEntry(
          existing.id,
          UpdateDreamYogaEntryInput(
            recallLevel: _recallLevel,
            lucidityLevel: _lucidityLevel,
            practiceStage: _practiceStage,
            dreamSigns: _dreamSigns,
            title: trimmedTitle.isEmpty ? null : trimmedTitle,
            clearTitle: trimmedTitle.isEmpty,
            narrative: trimmedNarrative.isEmpty ? null : trimmedNarrative,
            clearNarrative: trimmedNarrative.isEmpty,
            captureMode: captureMode,
            hasLocalAudio: hasAudio,
            wbtbUsed: _wbtbUsed,
            nightRitualCompleted: _nightRitualCompleted,
            mildIntentionUsed: _mildIntentionUsed,
          ),
        );
        bool isSameSession() =>
            !guard.isAwaitingMeConfirmation &&
            guard.confirmedAccountId == startAccountId &&
            guard.currentAuthEpoch == startEpoch &&
            guard.sessionGeneration == startGen;
        if (startAccountId.isNotEmpty && isSameSession()) {
          if (_draftAudioPath != null && _draftAudioPath!.isNotEmpty) {
            await _voiceService.attachDraftAudioToEntry(
              accountId: startAccountId,
              draftPath: _draftAudioPath!,
              entryId: saved.id,
              draftId: _draftId,
              isSessionValid: isSameSession,
            );
          } else if (_removeExistingAudio) {
            await _voiceService.deleteAudioForEntry(
              accountId: startAccountId,
              entryId: saved.id,
              isSessionValid: isSameSession,
            );
          }
        }
      } else {
        saved = await notifier.createEntry(
          CreateDreamYogaEntryInput(
            dreamDate: _dreamDate,
            recallLevel: _recallLevel,
            lucidityLevel: _lucidityLevel,
            practiceStage: _practiceStage,
            dreamSigns: _dreamSigns,
            title: trimmedTitle.isEmpty ? null : trimmedTitle,
            narrative: trimmedNarrative.isEmpty ? null : trimmedNarrative,
            captureMode: captureMode,
            hasLocalAudio: hasAudio,
            wbtbUsed: _wbtbUsed,
            nightRitualCompleted: _nightRitualCompleted,
            mildIntentionUsed: _mildIntentionUsed,
          ),
          draftAudioPath: _draftAudioPath,
          draftId: _draftId,
        );
      }

      ref.invalidate(dreamYogaPatternsProvider);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(meProvider, (prev, next) {
      final prevId = prev?.value?.id.trim() ?? '';
      final nextId = next.value?.id.trim() ?? '';
      if (prevId.isNotEmpty && nextId != prevId) {
        _dictationRequestSeq++;
        _recordingRequestSeq++;
        _isStartingDictation = false;
        _isStartingRecording = false;
        if (_isDictating) {
          setState(() => _isDictating = false);
        }
        unawaited(_voiceService.stopOnDeviceDictation());
        if (_isRecordingAudio || _isStartingRecording) {
          _recordingTimer?.cancel();
          setState(() => _isRecordingAudio = false);
        }
        unawaited(_voiceService.stopLocalAudioMemo());
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(dreamYogaSettingsProvider).value;
    final useUltraDark = settings?.ultraDarkAmberMode ?? true;
    final guard = ref.watch(dreamYogaSessionGuardProvider);
    final topSigns =
        ref.watch(dreamYogaPatternsProvider(30)).value?.topDreamSigns ??
        const <DreamTopSign>[];

    final availableSuggestions = topSigns
        .where(
          (sign) => !_dreamSigns.any(
            (existing) =>
                existing.category == sign.category &&
                existing.slug == sign.slug,
          ),
        )
        .take(6)
        .toList();

    final content = Builder(
      builder: (themedContext) {
        final theme = Theme.of(themedContext);
        final bottomInset = MediaQuery.viewInsetsOf(themedContext).bottom;
        final surfaceColor = useUltraDark
            ? DreamYogaColors.background
            : theme.scaffoldBackgroundColor;

        return Material(
          key: const ValueKey('dream_capture_surface'),
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: SingleChildScrollView(
                key: const ValueKey('dream_capture_scroll'),
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  padding24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.45,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: padding12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEditing
                                    ? l10n.dreamYogaCaptureTitleEdit
                                    : l10n.dreamYogaCaptureTitleNew,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _dreamDate,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(themedContext).pop(),
                          icon: const Icon(Icons.close),
                          tooltip: l10n.cancel,
                        ),
                      ],
                    ),
                    const SizedBox(height: padding8),
                    Text(
                      l10n.dreamYogaCapturePrivacyNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: padding16),

                    // Fila de captura de voz estrictamente en el dispositivo.
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey('dream_capture_dictate_button'),
                          onPressed: _sttAvailable == true && !_saving
                              ? _toggleDictation
                              : null,
                          icon: Icon(
                            _isDictating ? Icons.stop_circle_outlined : Icons.mic_none,
                          ),
                          label: Text(
                            _isDictating
                                ? l10n.dreamYogaDictateStop
                                : l10n.dreamYogaDictateOnDevice,
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('dream_capture_audio_button'),
                          onPressed: !_saving ? _toggleAudioRecording : null,
                          icon: Icon(
                            _isRecordingAudio
                                ? Icons.stop_circle_outlined
                                : Icons.graphic_eq_outlined,
                          ),
                          label: Text(
                            _isRecordingAudio
                                ? l10n.dreamYogaVoiceNoteStop(_recordingSeconds)
                                : l10n.dreamYogaVoiceNoteStart,
                          ),
                        ),
                      ],
                    ),
                    if (_sttAvailable == false) ...[
                      const SizedBox(height: padding8),
                      Text(
                        l10n.dreamYogaSttUnavailableNotice,
                        key: const ValueKey(
                          'dream_capture_stt_unavailable_notice',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ] else if (_voiceFeedbackMessage != null &&
                        _voiceFeedbackMessage!.isNotEmpty) ...[
                      const SizedBox(height: padding8),
                      Text(
                        _voiceFeedbackMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (_hasAttachedAudio) ...[
                      const SizedBox(height: 10),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: padding12,
                            vertical: padding8,
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.graphic_eq_outlined, size: 20),
                              const SizedBox(width: padding8),
                              Expanded(
                                child: Text(
                                  l10n.dreamYogaVoiceNoteReady,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              TextButton.icon(
                                key: const ValueKey(
                                  'dream_capture_play_audio_button',
                                ),
                                onPressed: _togglePlayback,
                                icon: Icon(
                                  _isPlayingAudio
                                      ? Icons.pause_circle_outline
                                      : Icons.play_circle_outline,
                                ),
                                label: Text(
                                  _isPlayingAudio
                                      ? l10n.dreamYogaVoiceNotePause
                                      : l10n.dreamYogaVoiceNotePlay,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey(
                                  'dream_capture_remove_audio_button',
                                ),
                                tooltip: l10n.dreamYogaVoiceNoteRemove,
                                onPressed: _removeAudio,
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: padding16),

                    // Selectores rápidos de 1 toque: Recuerdo y Lucidez.
                    _FieldHeading(l10n.dreamYogaSectionRecall),
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        for (final level in DreamRecallLevel.values)
                          ChoiceChip(
                            key: ValueKey('dream_recall_${level.wire}'),
                            label: Text(dreamRecallLabel(l10n, level)),
                            selected: _recallLevel == level,
                            onSelected: (_) =>
                                setState(() => _recallLevel = level),
                          ),
                      ],
                    ),
                    const SizedBox(height: padding16),
                    _FieldHeading(l10n.dreamYogaSectionLucidity),
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        for (final level in DreamLucidityLevel.values)
                          ChoiceChip(
                            key: ValueKey('dream_lucidity_${level.wire}'),
                            label: Text(dreamLucidityLabel(l10n, level)),
                            selected: _lucidityLevel == level,
                            onSelected: (_) =>
                                setState(() => _lucidityLevel = level),
                          ),
                      ],
                    ),
                    const SizedBox(height: padding16),

                    // Título y relato opcionales.
                    TextField(
                      key: const ValueKey('dream_capture_title_field'),
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.dreamYogaFieldTitleLabel,
                        hintText: l10n.dreamYogaFieldTitleHint,
                      ),
                    ),
                    const SizedBox(height: padding12),
                    TextField(
                      key: const ValueKey('dream_capture_narrative_field'),
                      controller: _narrativeController,
                      minLines: 3,
                      maxLines: 7,
                      decoration: InputDecoration(
                        labelText: l10n.dreamYogaFieldNarrativeLabel,
                        hintText: l10n.dreamYogaFieldNarrativeHint,
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: padding16),

                    // 4 Categorías de signos oníricos (LaBerge).
                    _FieldHeading(l10n.dreamYogaSectionDreamSigns),
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        for (final category in DreamSignCategory.values)
                          ChoiceChip(
                            key: ValueKey('dream_sign_cat_${category.wire}'),
                            label: Text(dreamSignCategoryLabel(l10n, category)),
                            selected: _selectedSignCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedSignCategory = category),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('dream_sign_input_field'),
                            controller: _signInputController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (value) =>
                                _addDreamSign(_selectedSignCategory, value),
                            decoration: InputDecoration(
                              hintText: l10n.dreamYogaDreamSignHint,
                            ),
                          ),
                        ),
                        const SizedBox(width: padding8),
                        OutlinedButton(
                          key: const ValueKey('dream_sign_add_button'),
                          onPressed: () => _addDreamSign(
                            _selectedSignCategory,
                            _signInputController.text,
                          ),
                          child: Text(l10n.dreamYogaDreamSignAdd),
                        ),
                      ],
                    ),
                    if (_dreamSigns.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: padding8,
                        runSpacing: padding8,
                        children: [
                          for (final sign in _dreamSigns)
                            InputChip(
                              key: ValueKey(
                                'dream_sign_chip_${sign.category.wire}_${sign.slug}',
                              ),
                              label: Text(
                                '${dreamSignCategoryLabel(l10n, sign.category)}: ${sign.label}',
                              ),
                              onDeleted: () => _removeDreamSign(sign),
                            ),
                        ],
                      ),
                    ],
                    if (availableSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        l10n.dreamYogaDreamSignSuggestions,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: padding8,
                        runSpacing: padding8,
                        children: [
                          for (final suggestion in availableSuggestions)
                            ActionChip(
                              key: ValueKey(
                                'dream_sign_suggest_${suggestion.slug}',
                              ),
                              avatar: const Icon(Icons.add, size: 16),
                              label: Text(suggestion.label),
                              onPressed: () => _addDreamSign(
                                suggestion.category,
                                suggestion.label,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: padding16),

                    // Etapa contemplativa (Wallace).
                    _FieldHeading(l10n.dreamYogaSectionPracticeStage),
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        for (final stage in DreamPracticeStage.values)
                          ChoiceChip(
                            key: ValueKey('dream_stage_${stage.wire}'),
                            label: Text(dreamPracticeStageLabel(l10n, stage)),
                            selected: _practiceStage == stage,
                            onSelected: (_) =>
                                setState(() => _practiceStage = stage),
                          ),
                      ],
                    ),
                    const SizedBox(height: padding16),

                    // Contexto opcional de práctica nocturna.
                    _FieldHeading(l10n.dreamYogaSectionContextToggles),
                    Wrap(
                      spacing: padding8,
                      runSpacing: padding8,
                      children: [
                        FilterChip(
                          key: const ValueKey('dream_toggle_night_ritual'),
                          label: Text(l10n.dreamYogaToggleNightRitual),
                          selected: _nightRitualCompleted,
                          onSelected: (v) =>
                              setState(() => _nightRitualCompleted = v),
                        ),
                        FilterChip(
                          key: const ValueKey('dream_toggle_mild'),
                          label: Text(l10n.dreamYogaToggleMild),
                          selected: _mildIntentionUsed,
                          onSelected: (v) =>
                              setState(() => _mildIntentionUsed = v),
                        ),
                        FilterChip(
                          key: const ValueKey('dream_toggle_wbtb'),
                          label: Text(l10n.dreamYogaToggleWbtb),
                          selected: _wbtbUsed,
                          onSelected: (v) => setState(() => _wbtbUsed = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: padding20),

                    if (guard.isAwaitingMeConfirmation) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          l10n.dreamYogaSessionSyncing,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    FilledButton(
                      key: const ValueKey('dream_capture_save_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      onPressed: _saving || guard.isAwaitingMeConfirmation
                          ? null
                          : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.dreamYogaSaveEntryCta),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (useUltraDark) {
      return Theme(data: dreamYogaUltraDarkTheme(context), child: content);
    }
    return content;
  }
}

class _FieldHeading extends StatelessWidget {
  const _FieldHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: padding8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
