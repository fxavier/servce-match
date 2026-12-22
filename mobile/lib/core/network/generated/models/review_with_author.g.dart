// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_with_author.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ReviewWithAuthorImpl _$$ReviewWithAuthorImplFromJson(
  Map<String, dynamic> json,
) => _$ReviewWithAuthorImpl(
  id: json['id'] as String,
  authorName: json['authorName'] as String,
  authorAvatarSeed: json['authorAvatarSeed'] as String,
  targetId: json['targetId'] as String,
  rating: (json['rating'] as num).toInt(),
  comment: json['comment'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  providerResponse: json['providerResponse'] as String?,
);

Map<String, dynamic> _$$ReviewWithAuthorImplToJson(
  _$ReviewWithAuthorImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'authorName': instance.authorName,
  'authorAvatarSeed': instance.authorAvatarSeed,
  'targetId': instance.targetId,
  'rating': instance.rating,
  'comment': instance.comment,
  'createdAt': instance.createdAt.toIso8601String(),
  'providerResponse': instance.providerResponse,
};
