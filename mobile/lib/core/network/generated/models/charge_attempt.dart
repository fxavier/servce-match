import 'package:freezed_annotation/freezed_annotation.dart';

import 'charge_attempt_status.dart';
import 'payment_wallet.dart';

part 'charge_attempt.freezed.dart';
part 'charge_attempt.g.dart';

/// Espelha o schema `ChargeAttempt` (resposta `202` de
/// `POST /v1/subscriptions/me/payments`).
@freezed
class ChargeAttempt with _$ChargeAttempt {
  const factory ChargeAttempt({
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required ChargeAttemptStatus chargeStatus,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required PaymentWallet wallet,
    required String maskedMsisdn,
  }) = _ChargeAttempt;

  factory ChargeAttempt.fromJson(Map<String, dynamic> json) =>
      _$ChargeAttemptFromJson(json);
}
