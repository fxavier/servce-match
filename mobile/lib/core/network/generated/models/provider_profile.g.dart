// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'provider_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProviderProfileImpl _$$ProviderProfileImplFromJson(
  Map<String, dynamic> json,
) => _$ProviderProfileImpl(
  id: json['id'] as String,
  displayName: json['displayName'] as String,
  headline: json['headline'] as String?,
  companyName: json['companyName'] as String?,
  ratingAvg: (json['ratingAvg'] as num).toDouble(),
  ratingCount: (json['ratingCount'] as num).toInt(),
  verified: json['verified'] as bool?,
  premiumBadge: json['premiumBadge'] as bool?,
  avatarUrl: json['avatarUrl'] as String?,
  bio: json['bio'] as String,
  categoryNames:
      (json['categoryNames'] as List<dynamic>).map((e) => e as String).toList(),
  zones:
      (json['zones'] as List<dynamic>)
          .map((e) => ProviderZone.fromJson(e as Map<String, dynamic>))
          .toList(),
  location: GeoPoint.fromJson(json['location'] as Map<String, dynamic>),
  ratingDistribution: RatingDistribution.fromJson(
    json['ratingDistribution'] as Map<String, dynamic>,
  ),
  portfolioImageUrls:
      (json['portfolioImageUrls'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
  memberSince: DateTime.parse(json['memberSince'] as String),
);

Map<String, dynamic> _$$ProviderProfileImplToJson(
  _$ProviderProfileImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'displayName': instance.displayName,
  'headline': instance.headline,
  'companyName': instance.companyName,
  'ratingAvg': instance.ratingAvg,
  'ratingCount': instance.ratingCount,
  'verified': instance.verified,
  'premiumBadge': instance.premiumBadge,
  'avatarUrl': instance.avatarUrl,
  'bio': instance.bio,
  'categoryNames': instance.categoryNames,
  'zones': instance.zones,
  'location': instance.location,
  'ratingDistribution': instance.ratingDistribution,
  'portfolioImageUrls': instance.portfolioImageUrls,
  'memberSince': instance.memberSince.toIso8601String(),
};
