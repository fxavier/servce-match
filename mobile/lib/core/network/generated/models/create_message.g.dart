// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CreateMessageImpl _$$CreateMessageImplFromJson(Map<String, dynamic> json) =>
    _$CreateMessageImpl(
      body: json['body'] as String,
      attachmentIds:
          (json['attachmentIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$$CreateMessageImplToJson(_$CreateMessageImpl instance) =>
    <String, dynamic>{
      'body': instance.body,
      'attachmentIds': instance.attachmentIds,
    };
