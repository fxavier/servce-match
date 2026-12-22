import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../locale/msisdn_mask.dart';
import 'payment_wallet.dart';

part 'payer_account.freezed.dart';
part 'payer_account.g.dart';

/// Espelha o schema `PayerAccount` (corpo de `PUT /v1/subscriptions/me/payer`).
///
/// Contém o número completo: só existe em memória durante o envio e nunca
/// pode ser registado em logs (CLAUDE.md §4).
@freezed
class PayerAccount with _$PayerAccount {
  const PayerAccount._();

  @JsonSerializable(includeIfNull: false)
  const factory PayerAccount({
    required String payerMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown, toJson: PaymentWallet.toWire)
    required PaymentWallet wallet,
  }) = _PayerAccount;

  /// O número completo nunca sai em toString() (logs, excepções).
  @override
  String toString() =>
      'PayerAccount(payerMsisdn: ${maskMsisdnForLog(payerMsisdn)}, wallet: $wallet)';

  factory PayerAccount.fromJson(Map<String, dynamic> json) =>
      _$PayerAccountFromJson(json);
}
