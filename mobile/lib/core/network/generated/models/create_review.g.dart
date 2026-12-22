// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CreateReviewImpl _$$CreateReviewImplFromJson(Map<String, dynamic> json) =>
    _$CreateReviewImpl(
      bookingId: json['bookingId'] as String,
      targetId: json['targetId'] as String,
      rating: (json['rating'] as num).toInt(),
      comment: json['comment'] as String?,
    );

Map<String, dynamic> _$$CreateReviewImplToJson(_$CreateReviewImpl instance) =>
    <String, dynamic>{
      'bookingId': instance.bookingId,
      'targetId': instance.targetId,
      'rating': instance.rating,
      if (instance.comment case final value?) 'comment': value,
    };
