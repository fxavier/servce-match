import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `ChargeAttemptStatus` de docs/api/openapi.yaml.
@JsonEnum(valueField: 'wireValue')
enum ChargeAttemptStatus {
  pushSent('PUSH_SENT'),
  alreadyPending('ALREADY_PENDING'),
  payerRejected('PAYER_REJECTED'),
  outcomeUnknown('OUTCOME_UNKNOWN'),
  unknown('__unknown__');

  const ChargeAttemptStatus(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == ChargeAttemptStatus.unknown
      ? throw ArgumentError.value(this, 'ChargeAttemptStatus', 'valor desconhecido não se envia')
      : wireValue;
}
