// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payer_account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PayerAccountImpl _$$PayerAccountImplFromJson(Map<String, dynamic> json) =>
    _$PayerAccountImpl(
      payerMsisdn: json['payerMsisdn'] as String,
      wallet: $enumDecode(
        _$PaymentWalletEnumMap,
        json['wallet'],
        unknownValue: PaymentWallet.unknown,
      ),
    );

Map<String, dynamic> _$$PayerAccountImplToJson(_$PayerAccountImpl instance) =>
    <String, dynamic>{
      'payerMsisdn': instance.payerMsisdn,
      'wallet': _$PaymentWalletEnumMap[instance.wallet]!,
    };

const _$PaymentWalletEnumMap = {
  PaymentWallet.mpesa: 'MPESA',
  PaymentWallet.emola: 'EMOLA',
  PaymentWallet.mkesh: 'MKESH',
  PaymentWallet.unknown: '__unknown__',
};
