import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `UrgencyLevel` de docs/api/openapi.yaml.
@JsonEnum(valueField: 'wireValue')
enum UrgencyLevel {
  low('LOW'),
  normal('NORMAL'),
  high('HIGH'),
  urgent('URGENT');

  const UrgencyLevel(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;
}
