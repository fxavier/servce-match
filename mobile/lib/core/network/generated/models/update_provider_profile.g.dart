// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_provider_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UpdateProviderProfileImpl _$$UpdateProviderProfileImplFromJson(
  Map<String, dynamic> json,
) => _$UpdateProviderProfileImpl(
  headline: json['headline'] as String,
  bio: json['bio'] as String?,
  categoryIds:
      (json['categoryIds'] as List<dynamic>).map((e) => e as String).toList(),
  regionCodes:
      (json['regionCodes'] as List<dynamic>).map((e) => e as String).toList(),
  portfolioImageIds:
      (json['portfolioImageIds'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
);

Map<String, dynamic> _$$UpdateProviderProfileImplToJson(
  _$UpdateProviderProfileImpl instance,
) => <String, dynamic>{
  'headline': instance.headline,
  if (instance.bio case final value?) 'bio': value,
  'categoryIds': instance.categoryIds,
  'regionCodes': instance.regionCodes,
  'portfolioImageIds': instance.portfolioImageIds,
};
