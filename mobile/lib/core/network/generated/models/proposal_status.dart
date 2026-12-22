import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `ProposalStatus` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
@JsonEnum(valueField: 'wireValue')
enum ProposalStatus {
  sent('SENT'),
  accepted('ACCEPTED'),
  rejected('REJECTED'),
  cancelled('CANCELLED'),
  expired('EXPIRED'),
  superseded('SUPERSEDED'),
  unknown('__unknown__');

  const ProposalStatus(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == ProposalStatus.unknown
      ? throw ArgumentError.value(this, 'ProposalStatus', 'valor desconhecido não se envia')
      : wireValue;
}
