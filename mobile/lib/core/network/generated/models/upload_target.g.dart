// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_target.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UploadTargetImpl _$$UploadTargetImplFromJson(Map<String, dynamic> json) =>
    _$UploadTargetImpl(
      imageId: json['imageId'] as String,
      uploadUrl: json['uploadUrl'] as String,
      method: json['method'] as String? ?? 'PUT',
      headers: Map<String, String>.from(json['headers'] as Map),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      maxSizeBytes: (json['maxSizeBytes'] as num?)?.toInt(),
    );

Map<String, dynamic> _$$UploadTargetImplToJson(_$UploadTargetImpl instance) =>
    <String, dynamic>{
      'imageId': instance.imageId,
      'uploadUrl': instance.uploadUrl,
      'method': instance.method,
      'headers': instance.headers,
      'expiresAt': instance.expiresAt.toIso8601String(),
      'maxSizeBytes': instance.maxSizeBytes,
    };
