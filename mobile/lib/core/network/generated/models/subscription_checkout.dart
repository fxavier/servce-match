import 'package:freezed_annotation/freezed_annotation.dart';

import 'charge_attempt_status.dart';
import 'payment_wallet.dart';
import 'subscription_status.dart';

part 'subscription_checkout.freezed.dart';
part 'subscription_checkout.g.dart';

/// Espelha o schema `SubscriptionCheckout` (resposta `201` de
/// `POST /v1/subscriptions`). A subscricao nunca fica `ACTIVE` aqui.
@freezed
class SubscriptionCheckout with _$SubscriptionCheckout {
  const factory SubscriptionCheckout({
    required String subscriptionId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    required SubscriptionStatus status,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required PaymentWallet wallet,
    required String maskedMsisdn,
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required ChargeAttemptStatus chargeStatus,
  }) = _SubscriptionCheckout;

  factory SubscriptionCheckout.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionCheckoutFromJson(json);
}
