import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `PaymentWallet` de docs/api/openapi.yaml (ADR-0018 D5).
@JsonEnum(valueField: 'wireValue')
enum PaymentWallet {
  mpesa('MPESA'),
  emola('EMOLA'),
  mkesh('MKESH'),
  unknown('__unknown__');

  const PaymentWallet(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == PaymentWallet.unknown
      ? throw ArgumentError.value(this, 'PaymentWallet', 'valor desconhecido não se envia')
      : wireValue;

  /// Para `@JsonKey(toJson:)` dos modelos de pedido: recusa `unknown`.
  static String toWire(PaymentWallet value) => value.outboundValue;
}
