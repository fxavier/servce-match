import 'package:freezed_annotation/freezed_annotation.dart';

part 'upload_target.freezed.dart';
part 'upload_target.g.dart';

/// Espelha o schema `UploadTarget` (resposta `201` de `POST /v1/uploads`).
///
/// O `PUT` para [uploadUrl] tem de levar exatamente [headers] - ver
/// `core/network/signed_upload.dart`.
@freezed
class UploadTarget with _$UploadTarget {
  const factory UploadTarget({
    required String imageId,
    required String uploadUrl,
    @Default('PUT') String method,
    required Map<String, String> headers,
    required DateTime expiresAt,
    int? maxSizeBytes,
  }) = _UploadTarget;

  factory UploadTarget.fromJson(Map<String, dynamic> json) =>
      _$UploadTargetFromJson(json);
}
