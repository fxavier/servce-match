// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'charge_attempt.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ChargeAttemptImpl _$$ChargeAttemptImplFromJson(Map<String, dynamic> json) =>
    _$ChargeAttemptImpl(
      chargeStatus: $enumDecode(
        _$ChargeAttemptStatusEnumMap,
        json['chargeStatus'],
        unknownValue: ChargeAttemptStatus.unknown,
      ),
      wallet: $enumDecode(
        _$PaymentWalletEnumMap,
        json['wallet'],
        unknownValue: PaymentWallet.unknown,
      ),
      maskedMsisdn: json['maskedMsisdn'] as String,
    );

Map<String, dynamic> _$$ChargeAttemptImplToJson(_$ChargeAttemptImpl instance) =>
    <String, dynamic>{
      'chargeStatus': _$ChargeAttemptStatusEnumMap[instance.chargeStatus]!,
      'wallet': _$PaymentWalletEnumMap[instance.wallet]!,
      'maskedMsisdn': instance.maskedMsisdn,
    };

const _$ChargeAttemptStatusEnumMap = {
  ChargeAttemptStatus.pushSent: 'PUSH_SENT',
  ChargeAttemptStatus.alreadyPending: 'ALREADY_PENDING',
  ChargeAttemptStatus.payerRejected: 'PAYER_REJECTED',
  ChargeAttemptStatus.outcomeUnknown: 'OUTCOME_UNKNOWN',
  ChargeAttemptStatus.unknown: '__unknown__',
};

const _$PaymentWalletEnumMap = {
  PaymentWallet.mpesa: 'MPESA',
  PaymentWallet.emola: 'EMOLA',
  PaymentWallet.mkesh: 'MKESH',
  PaymentWallet.unknown: '__unknown__',
};
