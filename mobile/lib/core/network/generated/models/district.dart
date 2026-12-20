import 'package:freezed_annotation/freezed_annotation.dart';

part 'district.freezed.dart';
part 'district.g.dart';

/// Espelha o schema `District` de docs/api/openapi.yaml (ADR-0017):
/// `code` é o P-code do distrito.
@freezed
class District with _$District {
  const factory District({
    required String code,
    required String name,
  }) = _District;

  factory District.fromJson(Map<String, dynamic> json) =>
      _$DistrictFromJson(json);
}
