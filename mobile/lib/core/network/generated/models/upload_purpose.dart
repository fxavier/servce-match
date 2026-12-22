import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `UploadPurpose` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
enum UploadPurpose {
  @JsonValue('REQUEST_ATTACHMENT')
  requestAttachment,
  @JsonValue('MESSAGE_ATTACHMENT')
  messageAttachment,
  @JsonValue('PROVIDER_PORTFOLIO')
  providerPortfolio,
  @JsonValue('PROVIDER_DOCUMENT')
  providerDocument,
  @JsonValue('AVATAR')
  avatar,
  @JsonValue('__unknown__')
  unknown,
}
