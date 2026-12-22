// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_subscription.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CreateSubscriptionImpl _$$CreateSubscriptionImplFromJson(
  Map<String, dynamic> json,
) => _$CreateSubscriptionImpl(
  payerMsisdn: json['payerMsisdn'] as String,
  wallet: $enumDecode(
    _$PaymentWalletEnumMap,
    json['wallet'],
    unknownValue: PaymentWallet.unknown,
  ),
  planId: json['planId'] as String,
);

Map<String, dynamic> _$$CreateSubscriptionImplToJson(
  _$CreateSubscriptionImpl instance,
) => <String, dynamic>{
  'payerMsisdn': instance.payerMsisdn,
  'wallet': _$PaymentWalletEnumMap[instance.wallet]!,
  'planId': instance.planId,
};

const _$PaymentWalletEnumMap = {
  PaymentWallet.mpesa: 'MPESA',
  PaymentWallet.emola: 'EMOLA',
  PaymentWallet.mkesh: 'MKESH',
  PaymentWallet.unknown: '__unknown__',
};
