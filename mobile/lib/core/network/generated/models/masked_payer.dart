import 'package:freezed_annotation/freezed_annotation.dart';

import 'payment_wallet.dart';

part 'masked_payer.freezed.dart';
part 'masked_payer.g.dart';

/// Espelha o schema `MaskedPayer`: o número completo nunca é devolvido.
@freezed
class MaskedPayer with _$MaskedPayer {
  const factory MaskedPayer({
    required String maskedMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required PaymentWallet wallet,
  }) = _MaskedPayer;

  factory MaskedPayer.fromJson(Map<String, dynamic> json) =>
      _$MaskedPayerFromJson(json);
}
