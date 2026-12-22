import 'package:json_annotation/json_annotation.dart';

/// Espelha o enum inline `SubscriptionPlan.interval` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
@JsonEnum(valueField: 'wireValue')
enum PlanInterval {
  monthly('MONTHLY'),
  unknown('__unknown__');

  const PlanInterval(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == PlanInterval.unknown
      ? throw ArgumentError.value(this, 'PlanInterval', 'valor desconhecido não se envia')
      : wireValue;
}
