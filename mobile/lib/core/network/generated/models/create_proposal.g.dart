// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_proposal.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CreateProposalImpl _$$CreateProposalImplFromJson(Map<String, dynamic> json) =>
    _$CreateProposalImpl(
      price: Money.fromJson(json['price'] as Map<String, dynamic>),
      description: json['description'] as String,
      leadTimeDays: (json['leadTimeDays'] as num?)?.toInt(),
      validUntil:
          json['validUntil'] == null
              ? null
              : DateTime.parse(json['validUntil'] as String),
    );

Map<String, dynamic> _$$CreateProposalImplToJson(
  _$CreateProposalImpl instance,
) => <String, dynamic>{
  'price': instance.price,
  'description': instance.description,
  'leadTimeDays': instance.leadTimeDays,
  'validUntil': instance.validUntil?.toIso8601String(),
};
