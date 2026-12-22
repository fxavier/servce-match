// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rating_distribution.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RatingDistributionImpl _$$RatingDistributionImplFromJson(
  Map<String, dynamic> json,
) => _$RatingDistributionImpl(
  fiveStars: (json['5'] as num).toInt(),
  fourStars: (json['4'] as num).toInt(),
  threeStars: (json['3'] as num).toInt(),
  twoStars: (json['2'] as num).toInt(),
  oneStar: (json['1'] as num).toInt(),
);

Map<String, dynamic> _$$RatingDistributionImplToJson(
  _$RatingDistributionImpl instance,
) => <String, dynamic>{
  '5': instance.fiveStars,
  '4': instance.fourStars,
  '3': instance.threeStars,
  '2': instance.twoStars,
  '1': instance.oneStar,
};
