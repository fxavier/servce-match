// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SubscriptionImpl _$$SubscriptionImplFromJson(Map<String, dynamic> json) =>
    _$SubscriptionImpl(
      id: json['id'] as String,
      providerId: json['providerId'] as String,
      planId: json['planId'] as String,
      status: $enumDecode(
        _$SubscriptionStatusEnumMap,
        json['status'],
        unknownValue: SubscriptionStatus.unknown,
      ),
      currentPeriodStart:
          json['currentPeriodStart'] == null
              ? null
              : DateTime.parse(json['currentPeriodStart'] as String),
      currentPeriodEnd:
          json['currentPeriodEnd'] == null
              ? null
              : DateTime.parse(json['currentPeriodEnd'] as String),
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool?,
      agreedPrice:
          json['agreedPrice'] == null
              ? null
              : Money.fromJson(json['agreedPrice'] as Map<String, dynamic>),
      payer:
          json['payer'] == null
              ? null
              : MaskedPayer.fromJson(json['payer'] as Map<String, dynamic>),
      graceEndsAt:
          json['graceEndsAt'] == null
              ? null
              : DateTime.parse(json['graceEndsAt'] as String),
    );

Map<String, dynamic> _$$SubscriptionImplToJson(_$SubscriptionImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'providerId': instance.providerId,
      'planId': instance.planId,
      'status': _$SubscriptionStatusEnumMap[instance.status]!,
      'currentPeriodStart': instance.currentPeriodStart?.toIso8601String(),
      'currentPeriodEnd': instance.currentPeriodEnd?.toIso8601String(),
      'cancelAtPeriodEnd': instance.cancelAtPeriodEnd,
      'agreedPrice': instance.agreedPrice,
      'payer': instance.payer,
      'graceEndsAt': instance.graceEndsAt?.toIso8601String(),
    };

const _$SubscriptionStatusEnumMap = {
  SubscriptionStatus.pending: 'PENDING',
  SubscriptionStatus.active: 'ACTIVE',
  SubscriptionStatus.pastDue: 'PAST_DUE',
  SubscriptionStatus.cancelled: 'CANCELLED',
  SubscriptionStatus.unknown: '__unknown__',
};
