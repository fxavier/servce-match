import 'package:freezed_annotation/freezed_annotation.dart';

import 'payment_wallet.dart';

part 'create_subscription.freezed.dart';
part 'create_subscription.g.dart';

/// Espelha o schema `CreateSubscription` (`allOf` `PayerAccount` + `planId`),
/// achatado. Contem o numero completo: nunca em logs (CLAUDE.md §4).
@freezed
class CreateSubscription with _$CreateSubscription {
  const factory CreateSubscription({
    required String payerMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required PaymentWallet wallet,
    required String planId,
  }) = _CreateSubscription;

  factory CreateSubscription.fromJson(Map<String, dynamic> json) =>
      _$CreateSubscriptionFromJson(json);
}
