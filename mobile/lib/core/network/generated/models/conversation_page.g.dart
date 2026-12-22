// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ConversationPageImpl _$$ConversationPageImplFromJson(
  Map<String, dynamic> json,
) => _$ConversationPageImpl(
  items:
      (json['items'] as List<dynamic>)
          .map((e) => ConversationSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
  page: PageMeta.fromJson(json['page'] as Map<String, dynamic>),
);

Map<String, dynamic> _$$ConversationPageImplToJson(
  _$ConversationPageImpl instance,
) => <String, dynamic>{'items': instance.items, 'page': instance.page};
