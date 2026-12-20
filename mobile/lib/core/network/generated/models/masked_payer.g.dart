// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'masked_payer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MaskedPayerImpl _$$MaskedPayerImplFromJson(Map<String, dynamic> json) =>
    _$MaskedPayerImpl(
      maskedMsisdn: json['maskedMsisdn'] as String,
      wallet: $enumDecode(
        _$PaymentWalletEnumMap,
        json['wallet'],
        unknownValue: PaymentWallet.unknown,
      ),
    );

Map<String, dynamic> _$$MaskedPayerImplToJson(_$MaskedPayerImpl instance) =>
    <String, dynamic>{
      'maskedMsisdn': instance.maskedMsisdn,
      'wallet': _$PaymentWalletEnumMap[instance.wallet]!,
    };

const _$PaymentWalletEnumMap = {
  PaymentWallet.mpesa: 'MPESA',
  PaymentWallet.emola: 'EMOLA',
  PaymentWallet.mkesh: 'MKESH',
  PaymentWallet.unknown: '__unknown__',
};
