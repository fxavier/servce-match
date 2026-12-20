import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `PaymentWallet` de docs/api/openapi.yaml (ADR-0018 D5).
enum PaymentWallet {
  @JsonValue('MPESA')
  mpesa,
  @JsonValue('EMOLA')
  emola,
  @JsonValue('MKESH')
  mkesh,
  @JsonValue('__unknown__')
  unknown,
}
