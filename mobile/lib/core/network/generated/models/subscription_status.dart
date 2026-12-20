import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `SubscriptionStatus` de docs/api/openapi.yaml.
///
/// [unknown] é a rede de segurança para valores acrescentados de forma
/// aditiva pelo servidor: a UI trata-o como estado neutro, nunca como erro.
enum SubscriptionStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('ACTIVE')
  active,
  @JsonValue('PAST_DUE')
  pastDue,
  @JsonValue('CANCELLED')
  cancelled,
  @JsonValue('__unknown__')
  unknown,
}
