// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_upload.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CreateUploadImpl _$$CreateUploadImplFromJson(Map<String, dynamic> json) =>
    _$CreateUploadImpl(
      purpose: $enumDecode(
        _$UploadPurposeEnumMap,
        json['purpose'],
        unknownValue: UploadPurpose.unknown,
      ),
      fileName: json['fileName'] as String?,
      contentType: json['contentType'] as String,
      contentLength: (json['contentLength'] as num).toInt(),
    );

Map<String, dynamic> _$$CreateUploadImplToJson(_$CreateUploadImpl instance) =>
    <String, dynamic>{
      'purpose': UploadPurpose.toWire(instance.purpose),
      if (instance.fileName case final value?) 'fileName': value,
      'contentType': instance.contentType,
      'contentLength': instance.contentLength,
    };

const _$UploadPurposeEnumMap = {
  UploadPurpose.requestAttachment: 'REQUEST_ATTACHMENT',
  UploadPurpose.messageAttachment: 'MESSAGE_ATTACHMENT',
  UploadPurpose.providerPortfolio: 'PROVIDER_PORTFOLIO',
  UploadPurpose.providerDocument: 'PROVIDER_DOCUMENT',
  UploadPurpose.avatar: 'AVATAR',
  UploadPurpose.unknown: '__unknown__',
};
