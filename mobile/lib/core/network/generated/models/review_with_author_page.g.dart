// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_with_author_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ReviewWithAuthorPageImpl _$$ReviewWithAuthorPageImplFromJson(
  Map<String, dynamic> json,
) => _$ReviewWithAuthorPageImpl(
  items:
      (json['items'] as List<dynamic>)
          .map((e) => ReviewWithAuthor.fromJson(e as Map<String, dynamic>))
          .toList(),
  page: PageMeta.fromJson(json['page'] as Map<String, dynamic>),
);

Map<String, dynamic> _$$ReviewWithAuthorPageImplToJson(
  _$ReviewWithAuthorPageImpl instance,
) => <String, dynamic>{'items': instance.items, 'page': instance.page};
