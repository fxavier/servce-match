import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `ChargeAttemptStatus` de docs/api/openapi.yaml.
enum ChargeAttemptStatus {
  @JsonValue('PUSH_SENT')
  pushSent,
  @JsonValue('ALREADY_PENDING')
  alreadyPending,
  @JsonValue('PAYER_REJECTED')
  payerRejected,
  @JsonValue('OUTCOME_UNKNOWN')
  outcomeUnknown,
  @JsonValue('__unknown__')
  unknown,
}
