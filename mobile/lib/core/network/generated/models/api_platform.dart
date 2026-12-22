import 'package:json_annotation/json_annotation.dart';

/// Espelha o schema `Platform` de docs/api/openapi.yaml.
///
/// Chama-se `ApiPlatform` (e não `Platform`) para não colidir com
/// `dart:io`'s `Platform`.
@JsonEnum(valueField: 'wireValue')
enum ApiPlatform {
  ios('IOS'),
  android('ANDROID'),
  web('WEB');

  const ApiPlatform(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;
}
