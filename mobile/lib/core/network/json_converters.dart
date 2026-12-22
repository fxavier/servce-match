import 'package:json_annotation/json_annotation.dart';

/// Data/hora de **pedido**: sempre UTC com offset (`...Z`), qualquer que seja
/// o fuso do [DateTime] local (o contrato é UTC; a apresentação em
/// `Africa/Maputo` é só da UI). Ler aceita qualquer ISO 8601.
class UtcIso8601Converter implements JsonConverter<DateTime?, String?> {
  const UtcIso8601Converter();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.parse(json);

  @override
  String? toJson(DateTime? object) => object?.toUtc().toIso8601String();
}
