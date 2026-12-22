// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ConversationSummaryImpl _$$ConversationSummaryImplFromJson(
  Map<String, dynamic> json,
) => _$ConversationSummaryImpl(
  id: json['id'] as String,
  counterpartName: json['counterpartName'] as String,
  counterpartAvatarSeed: json['counterpartAvatarSeed'] as String,
  lastMessagePreview: json['lastMessagePreview'] as String?,
  lastMessageAt:
      json['lastMessageAt'] == null
          ? null
          : DateTime.parse(json['lastMessageAt'] as String),
  unreadCount: (json['unreadCount'] as num).toInt(),
  requestTitle: json['requestTitle'] as String,
);

Map<String, dynamic> _$$ConversationSummaryImplToJson(
  _$ConversationSummaryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'counterpartName': instance.counterpartName,
  'counterpartAvatarSeed': instance.counterpartAvatarSeed,
  'lastMessagePreview': instance.lastMessagePreview,
  'lastMessageAt': instance.lastMessageAt?.toIso8601String(),
  'unreadCount': instance.unreadCount,
  'requestTitle': instance.requestTitle,
};
