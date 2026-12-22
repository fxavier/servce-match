import 'package:freezed_annotation/freezed_annotation.dart';

import 'geo_point.dart';

part 'address.freezed.dart';
part 'address.g.dart';

/// Espelha o schema `Address` de docs/api/openapi.yaml (ADR-0017):
/// `regionCode` = distrito (P-code), `provinceCode` = ISO 3166-2:MZ.
@freezed
class Address with _$Address {
  @JsonSerializable(includeIfNull: false)
  const factory Address({
    String? line1,
    String? line2,
    String? city,
    String? regionCode,
    String? provinceCode,
    String? country,
    GeoPoint? location,
  }) = _Address;

  factory Address.fromJson(Map<String, dynamic> json) =>
      _$AddressFromJson(json);
}
