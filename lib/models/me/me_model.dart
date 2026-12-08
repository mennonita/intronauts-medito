import 'package:freezed_annotation/freezed_annotation.dart';

part 'me_model.freezed.dart';
part 'me_model.g.dart';

/// Contacto general de coordinación para una sangha cuyo acceso está pausado.
@freezed
abstract class PausedSanghaContact with _$PausedSanghaContact {
  const factory PausedSanghaContact({
    required String id,
    required String name,
    String? contactName,
    String? contactEmail,
    String? contactPhone,
    String? contactNote,
  }) = _PausedSanghaContact;

  factory PausedSanghaContact.fromJson(Map<String, Object?> json) =>
      _$PausedSanghaContactFromJson(json);
}

/// Estado de acceso de alumno en las sanghas de la instalación.
@freezed
abstract class SanghaAccessInfo with _$SanghaAccessInfo {
  const SanghaAccessInfo._();

  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory SanghaAccessInfo({
    /// `'active' | 'partial_paused' | 'paused'`
    @Default('active') String status,
    @Default(<String>[]) List<String> activeSanghaIds,
    @Default(<PausedSanghaContact>[]) List<PausedSanghaContact> pausedSanghas,
  }) = _SanghaAccessInfo;

  bool get isPaused => status == 'paused';
  bool get isPartiallyPaused => status == 'partial_paused';
  bool get hasPausedSangha =>
      isPaused || isPartiallyPaused || pausedSanghas.isNotEmpty;

  factory SanghaAccessInfo.fromJson(Map<String, Object?> json) =>
      _$SanghaAccessInfoFromJson(json);
}

@freezed
abstract class MeModel with _$MeModel {
  const MeModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory MeModel({
    String? email,
    required String id,
    String? verifiedEmail,
    SanghaAccessInfo? sanghaAccess,
  }) = _MeModel;

  bool get isSanghaPaused => sanghaAccess?.isPaused == true;

  String? get effectiveEmail =>
      (verifiedEmail != null && verifiedEmail!.trim().isNotEmpty)
      ? verifiedEmail
      : email;

  factory MeModel.fromJson(Map<String, Object?> json) =>
      _$MeModelFromJson(json);
}
