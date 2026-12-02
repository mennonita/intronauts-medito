import 'package:freezed_annotation/freezed_annotation.dart';

part 'announcement_model.freezed.dart';
part 'announcement_model.g.dart';

@freezed
abstract class AnnouncementModel with _$AnnouncementModel {
  const factory AnnouncementModel({
    required String? id,
    required String? text,
    required String? colorBackground,
    required String? colorText,
    String? ctaTitle,
    String? ctaType,
    String? ctaPath,
    // Fecha ISO en que el comunicado deja de mostrarse (opcional).
    String? expiresAt,
    // Campos del comunicado completo (Casa Tíbet); permiten abrir su detalle.
    String? title,
    String? body,
    String? publishedAt,
    Map<String, dynamic>? sangha,
  }) = _AnnouncementModel;

  factory AnnouncementModel.fromJson(Map<String, Object?> json) =>
      _$AnnouncementModelFromJson(json);
}
