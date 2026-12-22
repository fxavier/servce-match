import 'package:freezed_annotation/freezed_annotation.dart';

import 'geo_point.dart';
import 'provider_zone.dart';
import 'rating_distribution.dart';

part 'provider_profile.freezed.dart';
part 'provider_profile.g.dart';

/// Espelha o schema `ProviderProfile` (`allOf` `ProviderSummary` + extras),
/// achatado: os campos de `ProviderSummary` vem primeiro.
@freezed
class ProviderProfile with _$ProviderProfile {
  const factory ProviderProfile({
    required String id,
    required String displayName,
    String? headline,
    String? companyName,
    required double ratingAvg,
    required int ratingCount,
    bool? verified,
    bool? premiumBadge,
    String? avatarUrl,
    required String bio,
    required List<String> categoryNames,
    required List<ProviderZone> zones,
    required GeoPoint location,
    required RatingDistribution ratingDistribution,
    required List<String> portfolioImageUrls,
    required DateTime memberSince,
  }) = _ProviderProfile;

  factory ProviderProfile.fromJson(Map<String, dynamic> json) =>
      _$ProviderProfileFromJson(json);
}
