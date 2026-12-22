// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AddressImpl _$$AddressImplFromJson(Map<String, dynamic> json) =>
    _$AddressImpl(
      line1: json['line1'] as String?,
      line2: json['line2'] as String?,
      city: json['city'] as String?,
      regionCode: json['regionCode'] as String?,
      provinceCode: json['provinceCode'] as String?,
      country: json['country'] as String?,
      location:
          json['location'] == null
              ? null
              : GeoPoint.fromJson(json['location'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$AddressImplToJson(_$AddressImpl instance) =>
    <String, dynamic>{
      if (instance.line1 case final value?) 'line1': value,
      if (instance.line2 case final value?) 'line2': value,
      if (instance.city case final value?) 'city': value,
      if (instance.regionCode case final value?) 'regionCode': value,
      if (instance.provinceCode case final value?) 'provinceCode': value,
      if (instance.country case final value?) 'country': value,
      if (instance.location case final value?) 'location': value,
    };
