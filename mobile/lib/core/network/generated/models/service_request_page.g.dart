// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_request_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ServiceRequestPageImpl _$$ServiceRequestPageImplFromJson(
  Map<String, dynamic> json,
) => _$ServiceRequestPageImpl(
  items:
      (json['items'] as List<dynamic>)
          .map((e) => ServiceRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
  page: PageMeta.fromJson(json['page'] as Map<String, dynamic>),
);

Map<String, dynamic> _$$ServiceRequestPageImplToJson(
  _$ServiceRequestPageImpl instance,
) => <String, dynamic>{'items': instance.items, 'page': instance.page};
