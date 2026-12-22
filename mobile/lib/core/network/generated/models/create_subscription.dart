import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../locale/msisdn_mask.dart';
import 'payment_wallet.dart';

part 'create_subscription.freezed.dart';
part 'create_subscription.g.dart';

/// Espelha o schema `CreateSubscription` (`allOf` `PayerAccount` + `planId`),
/// achatado. Contem o numero completo: nunca em logs (CLAUDE.md §4).
@freezed
class CreateSubscription with _$CreateSubscription {
  const CreateSubscription._();

  @JsonSerializable(includeIfNull: false)
  const factory CreateSubscription({
    required String payerMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown, toJson: PaymentWallet.toWire)
    required PaymentWallet wallet,
    required String planId,
  }) = _CreateSubscription;

  /// O número completo nunca sai em toString() (logs, excepções).
  @override
  String toString() =>
      'CreateSubscription(payerMsisdn: ${maskMsisdnForLog(payerMsisdn)}, wallet: $wallet, planId: $planId)';

  factory CreateSubscription.fromJson(Map<String, dynamic> json) =>
      _$CreateSubscriptionFromJson(json);
}
