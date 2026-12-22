// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MessagePageImpl _$$MessagePageImplFromJson(Map<String, dynamic> json) =>
    _$MessagePageImpl(
      items:
          (json['items'] as List<dynamic>)
              .map((e) => Message.fromJson(e as Map<String, dynamic>))
              .toList(),
      page: PageMeta.fromJson(json['page'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$MessagePageImplToJson(_$MessagePageImpl instance) =>
    <String, dynamic>{'items': instance.items, 'page': instance.page};
