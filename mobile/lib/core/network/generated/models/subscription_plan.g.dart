// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_plan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SubscriptionPlanImpl _$$SubscriptionPlanImplFromJson(
  Map<String, dynamic> json,
) => _$SubscriptionPlanImpl(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  price: Money.fromJson(json['price'] as Map<String, dynamic>),
  interval: $enumDecode(
    _$PlanIntervalEnumMap,
    json['interval'],
    unknownValue: PlanInterval.unknown,
  ),
  maxCategories: (json['maxCategories'] as num?)?.toInt(),
  maxAreas: (json['maxAreas'] as num?)?.toInt(),
  rankingBoost: (json['rankingBoost'] as num?)?.toInt() ?? 0,
  hasBadge: json['hasBadge'] as bool?,
  active: json['active'] as bool,
);

Map<String, dynamic> _$$SubscriptionPlanImplToJson(
  _$SubscriptionPlanImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'name': instance.name,
  'price': instance.price,
  'interval': _$PlanIntervalEnumMap[instance.interval]!,
  'maxCategories': instance.maxCategories,
  'maxAreas': instance.maxAreas,
  'rankingBoost': instance.rankingBoost,
  'hasBadge': instance.hasBadge,
  'active': instance.active,
};

const _$PlanIntervalEnumMap = {
  PlanInterval.monthly: 'MONTHLY',
  PlanInterval.unknown: '__unknown__',
};
