import 'package:freezed_annotation/freezed_annotation.dart';

import 'money.dart';
import 'plan_interval.dart';

part 'subscription_plan.freezed.dart';
part 'subscription_plan.g.dart';

/// Espelha o schema `SubscriptionPlan`. `maxCategories`/`maxAreas` a `null`
/// significam ilimitado.
@freezed
class SubscriptionPlan with _$SubscriptionPlan {
  const factory SubscriptionPlan({
    required String id,
    required String code,
    required String name,
    required Money price,
    @JsonKey(unknownEnumValue: PlanInterval.unknown)
    required PlanInterval interval,
    int? maxCategories,
    int? maxAreas,
    @Default(0) int rankingBoost,
    bool? hasBadge,
    required bool active,
  }) = _SubscriptionPlan;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionPlanFromJson(json);
}
