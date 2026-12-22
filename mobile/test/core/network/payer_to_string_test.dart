import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';

void main() {
  const msisdn = '+258841234567';

  test('CreateSubscription.toString never prints the full number', () {
    const body = CreateSubscription(
      payerMsisdn: msisdn,
      wallet: PaymentWallet.emola,
      planId: 'plan-1',
    );
    expect(body.toString(), isNot(contains('841234567')));
    expect(body.toString(), isNot(contains(msisdn)));
    expect(body.toString(), contains('plan-1'));
    // A serialização para o servidor mantém o número completo.
    expect(body.toJson()['payerMsisdn'], msisdn);
  });

  test('PayerAccount.toString never prints the full number', () {
    const body = PayerAccount(payerMsisdn: msisdn, wallet: PaymentWallet.emola);
    expect(body.toString(), isNot(contains('841234567')));
    expect(body.toString(), contains('67'));
    expect(body.toJson()['payerMsisdn'], msisdn);
  });
}
