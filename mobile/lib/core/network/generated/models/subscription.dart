import 'package:freezed_annotation/freezed_annotation.dart';

import 'masked_payer.dart';
import 'money.dart';
import 'subscription_status.dart';

part 'subscription.freezed.dart';
part 'subscription.g.dart';

/// Espelha o schema `Subscription` de docs/api/openapi.yaml.
///
/// `graceEndsAt` no passado significa graça terminada mesmo com
/// `status == PAST_DUE` (ADR-0018 D30); a regra vive em `features/subscription`.
@freezed
class Subscription with _$Subscription {
  const factory Subscription({
    required String id,
    required String providerId,
    required String planId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    required SubscriptionStatus status,
    DateTime? currentPeriodStart,
    DateTime? currentPeriodEnd,
    bool? cancelAtPeriodEnd,
    Money? agreedPrice,
    MaskedPayer? payer,
    DateTime? graceEndsAt,
  }) = _Subscription;

  factory Subscription.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionFromJson(json);
}
