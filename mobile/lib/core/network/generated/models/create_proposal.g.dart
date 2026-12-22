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
      validUntil: const UtcIso8601Converter().fromJson(
        json['validUntil'] as String?,
      ),
    );

Map<String, dynamic> _$$CreateProposalImplToJson(
  _$CreateProposalImpl instance,
) => <String, dynamic>{
  'price': instance.price,
  'description': instance.description,
  if (instance.leadTimeDays case final value?) 'leadTimeDays': value,
  if (const UtcIso8601Converter().toJson(instance.validUntil) case final value?)
    'validUntil': value,
};
