import '../../../core/network/generated/models/models.dart';

/// Texto da zona de um pedido para o prestador: distrito (ou cidade) e
/// província. Só usa os campos de zona do `Address`; **nunca** `line1`,
/// `line2` nem `location` — a morada exata não é do prestador (o servidor
/// devolve a zona, e a app não mostra nem calcula mais do que isso).
/// Códigos que não se resolvem em nome nunca aparecem. Devolve `null` quando
/// nada se pode mostrar.
String? zoneLabel(
  Address? address, {
  Map<String, String> districts = const {},
  Map<String, String> provinces = const {},
}) {
  if (address == null) return null;
  final city = address.city?.trim();
  final province = provinces[address.provinceCode];
  final parts = <String>[
    districts[address.regionCode] ?? ((city?.isEmpty ?? true) ? '' : city!),
    province ?? '',
  ].where((part) => part.isNotEmpty);
  // "Maputo" (distrito) em "Maputo" (província) não se repete.
  final unique = parts.toSet();
  return unique.isEmpty ? null : unique.join(', ');
}
