import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `RequestStatus` de docs/api/openapi.yaml.
///
/// Inclui [unknown] como rede de segurança: o servidor evolui de forma
/// aditiva (novos valores de enum) e uma app instalada há meses não pode
/// rebentar o parse por causa de um valor que ainda não conhece.
@JsonEnum(valueField: 'wireValue')
enum RequestStatus {
  draft('DRAFT'),
  published('PUBLISHED'),
  inNegotiation('IN_NEGOTIATION'),
  confirmed('CONFIRMED'),
  inProgress('IN_PROGRESS'),
  completed('COMPLETED'),
  cancelled('CANCELLED'),
  unknown('__unknown__');

  const RequestStatus(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == RequestStatus.unknown
      ? throw ArgumentError.value(this, 'RequestStatus', 'valor desconhecido não se envia')
      : wireValue;
}
