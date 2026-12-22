import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_provider_profile.freezed.dart';
part 'update_provider_profile.g.dart';

/// Espelha o schema `UpdateProviderProfile` (body de `PUT /v1/providers/me`).
/// Substituicao **total**: as listas descrevem o estado final.
@freezed
class UpdateProviderProfile with _$UpdateProviderProfile {
  @JsonSerializable(includeIfNull: false)
  const factory UpdateProviderProfile({
    required String headline,
    String? bio,
    required List<String> categoryIds,
    required List<String> regionCodes,
    required List<String> portfolioImageIds,
  }) = _UpdateProviderProfile;

  factory UpdateProviderProfile.fromJson(Map<String, dynamic> json) =>
      _$UpdateProviderProfileFromJson(json);
}
