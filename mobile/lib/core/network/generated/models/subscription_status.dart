import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `SubscriptionStatus` de docs/api/openapi.yaml.
///
/// [unknown] é a rede de segurança para valores acrescentados de forma
/// aditiva pelo servidor: a UI trata-o como estado neutro, nunca como erro.
@JsonEnum(valueField: 'wireValue')
enum SubscriptionStatus {
  pending('PENDING'),
  active('ACTIVE'),
  pastDue('PAST_DUE'),
  cancelled('CANCELLED'),
  unknown('__unknown__');

  const SubscriptionStatus(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == SubscriptionStatus.unknown
      ? throw ArgumentError.value(this, 'SubscriptionStatus', 'valor desconhecido não se envia')
      : wireValue;
}
