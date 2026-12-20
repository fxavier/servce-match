import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/subscription/domain/subscription_rules.dart';

Subscription _sub({
  SubscriptionStatus status = SubscriptionStatus.pastDue,
  DateTime? graceEndsAt,
  MaskedPayer? payer = const MaskedPayer(
    maskedMsisdn: '+258 84 ••• ••12',
    wallet: PaymentWallet.mpesa,
  ),
}) => Subscription(
  id: 's1',
  providerId: 'p1',
  planId: 'pl1',
  status: status,
  graceEndsAt: graceEndsAt,
  payer: payer,
);

void main() {
  final now = DateTime.utc(2026, 12, 20, 12);

  group('graça (ADR-0018 D30)', () {
    test('graceEndsAt no passado = terminada, nunca "em graça"', () {
      final s = _sub(graceEndsAt: now.subtract(const Duration(minutes: 1)));
      expect(graceHasEnded(s, now), isTrue);
      expect(isInGrace(s, now), isFalse);
    });

    test('graceEndsAt exatamente agora = terminada (falha fechada)', () {
      final s = _sub(graceEndsAt: now);
      expect(graceHasEnded(s, now), isTrue);
      expect(isInGrace(s, now), isFalse);
    });

    test('graceEndsAt no futuro = em graça', () {
      final s = _sub(graceEndsAt: now.add(const Duration(hours: 1)));
      expect(isInGrace(s, now), isTrue);
      expect(graceHasEnded(s, now), isFalse);
    });

    test('sem graceEndsAt ou fora de PAST_DUE não há graça', () {
      expect(isInGrace(_sub(), now), isFalse);
      expect(
        isInGrace(
          _sub(
            status: SubscriptionStatus.active,
            graceEndsAt: now.add(const Duration(hours: 1)),
          ),
          now,
        ),
        isFalse,
      );
    });
  });

  group('canPayNow', () {
    test('PENDING e PAST_DUE com pagador', () {
      expect(canPayNow(_sub(status: SubscriptionStatus.pending)), isTrue);
      expect(canPayNow(_sub()), isTrue);
    });
    test('não sem pagador, nem ACTIVE/CANCELLED/desconhecido', () {
      expect(canPayNow(_sub(payer: null)), isFalse);
      expect(canPayNow(_sub(status: SubscriptionStatus.active)), isFalse);
      expect(canPayNow(_sub(status: SubscriptionStatus.cancelled)), isFalse);
      expect(canPayNow(_sub(status: SubscriptionStatus.unknown)), isFalse);
    });
  });

  group('normalizeMsisdn', () {
    test('aceita formas equivalentes', () {
      for (final input in [
        '840000012',
        '84 000 0012',
        '+258840000012',
        '258840000012',
      ]) {
        expect(normalizeMsisdn(input), '+258840000012', reason: input);
      }
    });
    test('rejeita prefixos fora de 82-87 e tamanhos errados', () {
      for (final input in ['', '810000012', '88000001', '8400000123', 'abc']) {
        expect(normalizeMsisdn(input), isNull, reason: input);
      }
    });
  });
}
