import 'package:freezed_annotation/freezed_annotation.dart';

part 'provider_zone.freezed.dart';
part 'provider_zone.g.dart';

/// Espelha o schema `ProviderZone` (cobertura por distrito).
@freezed
class ProviderZone with _$ProviderZone {
  const factory ProviderZone({
    required String regionCode,
    required String label,
  }) = _ProviderZone;

  factory ProviderZone.fromJson(Map<String, dynamic> json) =>
      _$ProviderZoneFromJson(json);
}
