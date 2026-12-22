// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MessageImpl _$$MessageImplFromJson(Map<String, dynamic> json) =>
    _$MessageImpl(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderId: json['senderId'] as String,
      body: json['body'] as String,
      attachments:
          (json['attachments'] as List<dynamic>?)
              ?.map((e) => ImageRef.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <ImageRef>[],
      sentAt: DateTime.parse(json['sentAt'] as String),
      readAt:
          json['readAt'] == null
              ? null
              : DateTime.parse(json['readAt'] as String),
    );

Map<String, dynamic> _$$MessageImplToJson(_$MessageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'conversationId': instance.conversationId,
      'senderId': instance.senderId,
      'body': instance.body,
      'attachments': instance.attachments,
      'sentAt': instance.sentAt.toIso8601String(),
      'readAt': instance.readAt?.toIso8601String(),
    };
