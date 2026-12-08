import 'package:freezed_annotation/freezed_annotation.dart';

part 'track.freezed.dart';
part 'track.g.dart';

Object? _readMinPauseAfterMs(Map<dynamic, dynamic> json, String key) {
  final ms = json['minPauseAfterMs'];
  if (ms is num) return ms.round();
  final seconds = json['minPauseAfterSeconds'];
  if (seconds is num) return (seconds * 1000).round();
  return 0;
}

Object? _readVariantId(Map<dynamic, dynamic> json, String key) {
  final id = json['id'];
  if (id is String && id.isNotEmpty) return id;
  final kind = json['kind'];
  if (kind is String && kind.isNotEmpty) return kind;
  return 'full';
}

Object? _readVariantDurationMs(Map<dynamic, dynamic> json, String key) {
  final ms = json['durationMs'];
  if (ms is num) return ms.round();
  final seconds = json['durationSeconds'];
  if (seconds is num) return (seconds * 1000).round();
  return 0;
}

Object? _readVariantPauseAfterMs(Map<dynamic, dynamic> json, String key) {
  final ms = json['pauseAfterMs'];
  if (ms is num) return ms.round();
  final seconds = json['pauseAfterSeconds'];
  if (seconds is num) return (seconds * 1000).round();
  return null;
}

@freezed
abstract class Track with _$Track {
  const Track._();

  const factory Track({
    required String id,
    required String title,
    String? subtitle,
    required String description,
    required String coverUrl,
    required bool isPublished,
    @Default(false) bool isLiked,
    required bool hasBackgroundSound,
    @Default(null) TrackArtist? artist,
    @Default(<TrackVoice>[]) @JsonKey(name: 'audio') List<TrackVoice> voices,
    @JsonKey(includeIfNull: false) String? partsRevision,
    @JsonKey(includeIfNull: false) List<TrackPart>? parts,
    @Default(true) bool modularEntitled,
  }) = _Track;

  factory Track.fromJson(Map<String, Object?> json) => _$TrackFromJson(json);

  bool get hasParts => (parts?.length ?? 0) >= 2;

  /// Indica si la meditación ofrece partes opcionales o variantes armables.
  bool get hasModularOptions =>
      (parts ?? const <TrackPart>[]).any((part) => part.isCustomizable);
}

@freezed
abstract class TrackPartVariant with _$TrackPartVariant {
  const factory TrackPartVariant({
    @JsonKey(readValue: _readVariantId) required String id,
    @Default('') String label,
    @Default('full') String kind,
    @JsonKey(readValue: _readVariantDurationMs) required int durationMs,
    @JsonKey(includeIfNull: false, readValue: _readVariantPauseAfterMs)
    int? pauseAfterMs,
  }) = _TrackPartVariant;

  factory TrackPartVariant.fromJson(Map<String, Object?> json) =>
      _$TrackPartVariantFromJson(json);
}

@freezed
abstract class TrackPart with _$TrackPart {
  const TrackPart._();

  const factory TrackPart({
    required String id,
    required String title,
    required int durationMs,
    required int defaultPauseAfterMs,
    @JsonKey(includeIfNull: false) String? sectionGroup,
    @Default(false) bool optional,
    @Default(true) bool defaultEnabled,
    @Default(0) @JsonKey(readValue: _readMinPauseAfterMs) int minPauseAfterMs,
    @Default(true) bool allowExtraSilence,
    @Default(1.0) double silenceWeight,
    @Default(<TrackPartVariant>[]) List<TrackPartVariant> variants,
  }) = _TrackPart;

  factory TrackPart.fromJson(Map<String, Object?> json) =>
      _$TrackPartFromJson(json);

  bool get isCustomizable => optional || variants.isNotEmpty;

  TrackPartVariant? variantById(String? variantId) {
    if (variantId == null || variantId.isEmpty) return null;
    for (final variant in variants) {
      if (variant.id == variantId || variant.kind == variantId) {
        return variant;
      }
    }
    return null;
  }

  int effectiveDurationMs(String? variantId) =>
      variantById(variantId)?.durationMs ?? durationMs;

  int effectiveDefaultPauseAfterMs(String? variantId) =>
      variantById(variantId)?.pauseAfterMs ?? defaultPauseAfterMs;
}

@freezed
abstract class TrackArtist with _$TrackArtist {
  const factory TrackArtist({required String name, required String path}) =
      _TrackArtist;

  factory TrackArtist.fromJson(Map<String, Object?> json) =>
      _$TrackArtistFromJson(json);
}

@freezed
abstract class TrackVoice with _$TrackVoice {
  const factory TrackVoice({
    String? guideName,
    @Default(<TrackAudioFile>[])
    @JsonKey(name: 'files')
    List<TrackAudioFile> audioFiles,
  }) = _TrackVoice;

  factory TrackVoice.fromJson(Map<String, Object?> json) =>
      _$TrackVoiceFromJson(json);
}

@freezed
abstract class TrackAudioFile with _$TrackAudioFile {
  const factory TrackAudioFile({
    required String id,
    required String path,
    required int duration,
  }) = _TrackAudioFile;

  factory TrackAudioFile.fromJson(Map<String, Object?> json) =>
      _$TrackAudioFileFromJson(json);
}
