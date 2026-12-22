import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/subscription/presentation/checkout_controller.dart';
import 'package:mobile/features/subscription/presentation/checkout_status.dart';
import 'package:mobile/features/subscription/presentation/subscription_plans_screen.dart';
import 'package:mobile/shared/widgets/plan_card.dart';
import 'package:mobile/features/subscription/presentation/subscription_providers.dart';
import 'package:mobile/features/subscription/presentation/subscription_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';

import '../golden_harness.dart';

final _now = DateTime.utc(2026, 12, 22, 12);

const _plans = [
  SubscriptionPlan(
    id: 'plan-basic',
    code: 'basic',
    name: 'Básico',
    price: Money(amountCents: 150000, currency: 'MZN'),
    interval: PlanInterval.monthly,
    maxCategories: 3,
    maxAreas: 1,
    active: true,
  ),
  SubscriptionPlan(
    id: 'plan-pro',
    code: 'professional',
    name: 'Profissional',
    price: Money(amountCents: 350000, currency: 'MZN'),
    interval: PlanInterval.monthly,
    rankingBoost: 5,
    hasBadge: true,
    active: true,
  ),
];

Subscription _sub({
  SubscriptionStatus status = SubscriptionStatus.active,
  bool? cancelAtPeriodEnd,
}) => Subscription(
  id: 's1',
  providerId: 'p1',
  planId: 'plan-basic',
  status: status,
  agreedPrice: const Money(amountCents: 150000, currency: 'MZN'),
  currentPeriodEnd: DateTime.utc(2027, 1, 20),
  cancelAtPeriodEnd: cancelAtPeriodEnd,
  payer: const MaskedPayer(
    maskedMsisdn: '+258 84 ••• ••12',
    wallet: PaymentWallet.mpesa,
  ),
);

List<Override> _base(Subscription? sub) => [
  isOnlineProvider.overrideWithValue(true),
  checkoutClockProvider.overrideWithValue(() => _now),
  mySubscriptionProvider.overrideWith((ref) async => sub),
  subscriptionPlansProvider.overrideWith((ref) async => _plans),
];

/// Goldens da lane de subscrição: planos, espera pelo push (número mascarado
/// pelo servidor), push expirado e não renovação declarada.
void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  goldenMatrix(
    'subscription_plans',
    () => const SubscriptionPlansScreen(),
    scrollable: false,
    overrides: _base(null),
  );

  // Componentes (a lista da subscrição empurra o estado do push para baixo da
  // dobra em 360x640): o aviso de espera e o de expirado vistos por inteiro.
  goldenMatrix(
    'subscription_waiting_push',
    () => CheckoutStatusView(
      state: CheckoutWaiting(
        const ChargeAttempt(
          chargeStatus: ChargeAttemptStatus.pushSent,
          wallet: PaymentWallet.mpesa,
          maskedMsisdn: '+258 84 ••• ••12',
        ),
        DateTime.utc(2026, 12, 22, 12, 15),
      ),
    ),
    overrides: _base(null),
  );

  goldenMatrix(
    'subscription_push_expired',
    () => const CheckoutStatusView(state: CheckoutExpired()),
    overrides: _base(null),
  );

  goldenMatrix(
    'subscription_non_renewal',
    () => const SubscriptionScreen(),
    scrollable: false,
    overrides: _base(_sub(cancelAtPeriodEnd: true)),
  );

  goldenMatrix(
    'subscription_plan_card',
    () => PlanCard(plan: _plans[1], onChoose: () {}),
    overrides: _base(null),
  );
}
