// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_checkout.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SubscriptionCheckoutImpl _$$SubscriptionCheckoutImplFromJson(
  Map<String, dynamic> json,
) => _$SubscriptionCheckoutImpl(
  subscriptionId: json['subscriptionId'] as String,
  status: $enumDecode(
    _$SubscriptionStatusEnumMap,
    json['status'],
    unknownValue: SubscriptionStatus.unknown,
  ),
  wallet: $enumDecode(
    _$PaymentWalletEnumMap,
    json['wallet'],
    unknownValue: PaymentWallet.unknown,
  ),
  maskedMsisdn: json['maskedMsisdn'] as String,
  chargeStatus: $enumDecode(
    _$ChargeAttemptStatusEnumMap,
    json['chargeStatus'],
    unknownValue: ChargeAttemptStatus.unknown,
  ),
);

Map<String, dynamic> _$$SubscriptionCheckoutImplToJson(
  _$SubscriptionCheckoutImpl instance,
) => <String, dynamic>{
  'subscriptionId': instance.subscriptionId,
  'status': _$SubscriptionStatusEnumMap[instance.status]!,
  'wallet': _$PaymentWalletEnumMap[instance.wallet]!,
  'maskedMsisdn': instance.maskedMsisdn,
  'chargeStatus': _$ChargeAttemptStatusEnumMap[instance.chargeStatus]!,
};

const _$SubscriptionStatusEnumMap = {
  SubscriptionStatus.pending: 'PENDING',
  SubscriptionStatus.active: 'ACTIVE',
  SubscriptionStatus.pastDue: 'PAST_DUE',
  SubscriptionStatus.cancelled: 'CANCELLED',
  SubscriptionStatus.unknown: '__unknown__',
};

const _$PaymentWalletEnumMap = {
  PaymentWallet.mpesa: 'MPESA',
  PaymentWallet.emola: 'EMOLA',
  PaymentWallet.mkesh: 'MKESH',
  PaymentWallet.unknown: '__unknown__',
};

const _$ChargeAttemptStatusEnumMap = {
  ChargeAttemptStatus.pushSent: 'PUSH_SENT',
  ChargeAttemptStatus.alreadyPending: 'ALREADY_PENDING',
  ChargeAttemptStatus.payerRejected: 'PAYER_REJECTED',
  ChargeAttemptStatus.outcomeUnknown: 'OUTCOME_UNKNOWN',
  ChargeAttemptStatus.unknown: '__unknown__',
};
