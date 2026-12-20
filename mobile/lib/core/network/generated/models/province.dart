import 'package:freezed_annotation/freezed_annotation.dart';

import 'district.dart';

part 'province.freezed.dart';
part 'province.g.dart';

/// Espelha o schema `Province` de docs/api/openapi.yaml (ADR-0017):
/// `code` é ISO 3166-2:MZ.
@freezed
class Province with _$Province {
  const factory Province({
    required String code,
    required String name,
    required List<District> districts,
  }) = _Province;

  factory Province.fromJson(Map<String, dynamic> json) =>
      _$ProvinceFromJson(json);
}
