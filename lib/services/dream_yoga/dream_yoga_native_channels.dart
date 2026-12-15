import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:record/record.dart';

const String kDreamYogaStorageChannelName = 'com.intronauts/dream_yoga_storage';
const String kDreamYogaVoiceChannelName = 'com.intronauts/dream_yoga_voice';

/// Canal nativo de almacenamiento local sin respaldo en la nube (iCloud / Android Backup).
abstract interface class DreamYogaStorageChannel {
  Future<String> getNoBackupAudioDir();

  Future<bool> excludePathFromBackup(String path);
}

class MethodChannelDreamYogaStorage implements DreamYogaStorageChannel {
  MethodChannelDreamYogaStorage({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(kDreamYogaStorageChannelName);

  @visibleForTesting
  static bool? debugAllowNativeChannels;

  static bool get _supportsNativeChannel =>
      debugAllowNativeChannels ?? (Platform.isIOS || Platform.isAndroid);

  final MethodChannel _channel;

  @override
  Future<String> getNoBackupAudioDir() async {
    if (!_supportsNativeChannel) {
      throw MissingPluginException(
        'Native Dream Yoga storage channel is only available on iOS/Android.',
      );
    }
    final path = await _channel.invokeMethod<String>('getNoBackupAudioDir');
    if (path == null || path.trim().isEmpty) {
      throw StateError(
        'El canal nativo no devolvió un directorio sin respaldo.',
      );
    }
    return path.trim();
  }

  @override
  Future<bool> excludePathFromBackup(String path) async {
    if (!_supportsNativeChannel) {
      return false;
    }
    final result = await _channel.invokeMethod<bool>('excludePathFromBackup', {
      'path': path,
    });
    return result == true;
  }
}

enum DreamDictationEventType { transcript, error, done }

@immutable
class DreamDictationEvent {
  const DreamDictationEvent.transcript({
    required this.text,
    required this.isFinal,
  }) : type = DreamDictationEventType.transcript,
       errorCode = null,
       errorMessage = null;

  const DreamDictationEvent.error({
    required String code,
    String? message,
  }) : type = DreamDictationEventType.error,
       text = null,
       isFinal = false,
       errorCode = code,
       errorMessage = message;

  const DreamDictationEvent.done()
    : type = DreamDictationEventType.done,
      text = null,
      isFinal = true,
      errorCode = null,
      errorMessage = null;

  final DreamDictationEventType type;
  final String? text;
  final bool isFinal;
  final String? errorCode;
  final String? errorMessage;

  // PRIVACY: Never log transcribed dream text in toString().
  @override
  String toString() =>
      'DreamDictationEvent(type: ${type.name}, isFinal: $isFinal, errorCode: $errorCode)';
}

/// Canal nativo de dictado ESTRICTAMENTE en el dispositivo (nunca nube).
abstract interface class DreamYogaVoiceChannel {
  Stream<DreamDictationEvent> get events;

  Future<bool> isOnDeviceSttAvailable({String? locale});

  Future<void> startOnDeviceDictation({String? locale});

  Future<void> stopOnDeviceDictation();

  void dispose();
}

class MethodChannelDreamYogaVoice implements DreamYogaVoiceChannel {
  MethodChannelDreamYogaVoice({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(kDreamYogaVoiceChannelName);

  final MethodChannel _channel;
  final StreamController<DreamDictationEvent> _controller =
      StreamController<DreamDictationEvent>.broadcast();
  bool _handlerRegistered = false;
  bool _dictationActive = false;

  void _ensureHandlerRegistered() {
    if (_handlerRegistered) return;
    _channel.setMethodCallHandler(_handleNativeCallback);
    _handlerRegistered = true;
  }

  @override
  Stream<DreamDictationEvent> get events => _controller.stream;

  Future<void> _handleNativeCallback(MethodCall call) async {
    if (_controller.isClosed) return;
    switch (call.method) {
      case 'onTranscript':
        final args = call.arguments is Map
            ? Map<String, dynamic>.from(call.arguments as Map)
            : const <String, dynamic>{};
        final text = args['text']?.toString() ?? '';
        final isFinal = args['isFinal'] == true;
        _controller.add(
          DreamDictationEvent.transcript(text: text, isFinal: isFinal),
        );
      case 'onError':
        _dictationActive = false;
        final args = call.arguments is Map
            ? Map<String, dynamic>.from(call.arguments as Map)
            : const <String, dynamic>{};
        _controller.add(
          DreamDictationEvent.error(
            code: args['code']?.toString() ?? 'recognition_error',
            message: args['message']?.toString(),
          ),
        );
      case 'onDone':
        _dictationActive = false;
        _controller.add(const DreamDictationEvent.done());
    }
  }

  @override
  Future<bool> isOnDeviceSttAvailable({String? locale}) async {
    if (!(MethodChannelDreamYogaStorage.debugAllowNativeChannels ??
        (Platform.isIOS || Platform.isAndroid))) {
      return false;
    }
    try {
      final result = await _channel.invokeMethod<bool>(
        'isOnDeviceSttAvailable',
        locale != null && locale.trim().isNotEmpty
            ? {'locale': locale.trim()}
            : null,
      );
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> startOnDeviceDictation({String? locale}) async {
    if (!(MethodChannelDreamYogaStorage.debugAllowNativeChannels ??
        (Platform.isIOS || Platform.isAndroid))) {
      throw PlatformException(
        code: 'on_device_unavailable',
        message: 'El dictado sin conexión no está disponible en este dispositivo.',
      );
    }
    _ensureHandlerRegistered();
    await _channel.invokeMethod<void>(
      'startOnDeviceDictation',
      locale != null && locale.trim().isNotEmpty
          ? {'locale': locale.trim()}
          : null,
    );
    _dictationActive = true;
  }

  @override
  Future<void> stopOnDeviceDictation() async {
    if (!_dictationActive) return;
    _dictationActive = false;
    try {
      await _channel.invokeMethod<void>('stopOnDeviceDictation');
    } on MissingPluginException {
      // Sin canal en pruebas headless.
    }
  }

  @override
  void dispose() {
    _dictationActive = false;
    if (_handlerRegistered) {
      try {
        _channel.setMethodCallHandler(null);
      } catch (_) {}
      _handlerRegistered = false;
    }
    unawaited(_controller.close());
  }
}

/// Grabador local de notas de voz (envuelve `package:record` para pruebas sin hardware).
abstract interface class DreamAudioRecorder {
  Future<bool> hasPermission();

  Future<void> startRecording({required String outputPath});

  Future<String?> stopRecording();

  Future<void> cancelRecording();

  Future<bool> isRecording();

  Future<void> dispose();
}

/// Envoltorio perezoso de [AudioRecorder]: no reserva recursos nativos ni abre
/// canales del plugin `record` hasta que el usuario inicia una nota de voz.
class RecordPluginDreamAudioRecorder implements DreamAudioRecorder {
  RecordPluginDreamAudioRecorder({AudioRecorder? recorder})
    : _recorder = recorder;

  AudioRecorder? _recorder;

  AudioRecorder _ensureRecorder() => _recorder ??= AudioRecorder();

  @override
  Future<bool> hasPermission() => _ensureRecorder().hasPermission();

  @override
  Future<void> startRecording({required String outputPath}) async {
    await _ensureRecorder().start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: outputPath,
    );
  }

  @override
  Future<String?> stopRecording() async {
    final recorder = _recorder;
    if (recorder == null) return null;
    return recorder.stop();
  }

  @override
  Future<void> cancelRecording() async {
    final recorder = _recorder;
    if (recorder == null) return;
    await recorder.cancel();
  }

  @override
  Future<bool> isRecording() async {
    final recorder = _recorder;
    if (recorder == null) return false;
    return recorder.isRecording();
  }

  @override
  Future<void> dispose() async {
    final recorder = _recorder;
    _recorder = null;
    if (recorder != null) {
      await recorder.dispose();
    }
  }
}
