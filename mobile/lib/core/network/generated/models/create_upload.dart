import 'package:freezed_annotation/freezed_annotation.dart';

import 'upload_purpose.dart';

part 'create_upload.freezed.dart';
part 'create_upload.g.dart';

/// Espelha o schema `CreateUpload` (body de `POST /v1/uploads`).
///
/// `contentType` em {image/jpeg, image/png, image/webp, application/pdf};
/// `contentLength` e o tamanho exato em bytes e faz parte da assinatura.
@freezed
class CreateUpload with _$CreateUpload {
  @JsonSerializable(includeIfNull: false)
  const factory CreateUpload({
    @JsonKey(unknownEnumValue: UploadPurpose.unknown, toJson: UploadPurpose.toWire)
    required UploadPurpose purpose,
    String? fileName,
    required String contentType,
    required int contentLength,
  }) = _CreateUpload;

  factory CreateUpload.fromJson(Map<String, dynamic> json) =>
      _$CreateUploadFromJson(json);
}
