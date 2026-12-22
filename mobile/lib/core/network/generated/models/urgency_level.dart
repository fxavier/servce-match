import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `UrgencyLevel` de docs/api/openapi.yaml.
///
/// Inclui [unknown] como rede de segurança para valores novos do servidor.
@JsonEnum(valueField: 'wireValue')
enum UrgencyLevel {
  low('LOW'),
  normal('NORMAL'),
  high('HIGH'),
  urgent('URGENT'),
  unknown('__unknown__');

  const UrgencyLevel(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor. Um `unknown` só existe ao ler respostas.
  String get outboundValue => this == UrgencyLevel.unknown
      ? throw ArgumentError.value(this, 'UrgencyLevel', 'valor desconhecido não se envia')
      : wireValue;

  /// Para `@JsonKey(toJson:)` dos modelos de pedido: recusa `unknown`.
  static String? toWire(UrgencyLevel? value) => value?.outboundValue;
}
