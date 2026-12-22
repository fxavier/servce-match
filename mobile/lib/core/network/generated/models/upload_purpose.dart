import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `UploadPurpose` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
@JsonEnum(valueField: 'wireValue')
enum UploadPurpose {
  requestAttachment('REQUEST_ATTACHMENT'),
  messageAttachment('MESSAGE_ATTACHMENT'),
  providerPortfolio('PROVIDER_PORTFOLIO'),
  providerDocument('PROVIDER_DOCUMENT'),
  avatar('AVATAR'),
  unknown('__unknown__');

  const UploadPurpose(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == UploadPurpose.unknown
      ? throw ArgumentError.value(this, 'UploadPurpose', 'valor desconhecido não se envia')
      : wireValue;

  /// Para `@JsonKey(toJson:)` dos modelos de pedido: recusa `unknown`.
  static String toWire(UploadPurpose value) => value.outboundValue;
}
