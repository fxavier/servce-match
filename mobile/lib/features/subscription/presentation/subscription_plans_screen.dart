import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/plan_card.dart';
import 'checkout_controller.dart';
import 'checkout_status.dart';
import 'payer_form_sheet.dart';
import 'subscription_providers.dart';

/// Planos ativos e início da subscrição: escolher plano, número pagador e
/// carteira, e enviar o pedido de pagamento por push. A espera pela
/// confirmação mostra-se no ecrã da subscrição (que fica por baixo).
class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(subscriptionPlansProvider);
    final checkout = ref.watch(checkoutControllerProvider);
    final submitting = checkout is CheckoutSubmitting;

    // A subscrição foi criada (push enviado, recusado ou sem resposta
    // conclusiva): o acompanhamento passa para o ecrã da subscrição.
    ref.listen<CheckoutState>(checkoutControllerProvider, (_, next) {
      if (next is CheckoutWaiting ||
          next is CheckoutPayerRejected ||
          next is CheckoutOutcomeUnknown) {
        if (context.canPop()) context.pop();
      }
    });

    Future<void> choose(SubscriptionPlan plan) async {
      final payer = await PayerFormSheet.collectPayer(
        context,
        title: l10n.subscription_subscribe_title(plan.name),
        hint: l10n.subscription_subscribe_hint,
        saveLabel: l10n.subscription_subscribe_cta,
      );
      if (payer == null || !context.mounted) return;
      await ref
          .read(checkoutControllerProvider.notifier)
          .subscribe(
            CreateSubscription(
              payerMsisdn: payer.payerMsisdn,
              wallet: payer.wallet,
              planId: plan.id,
            ),
          );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscription_plans_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          // Fixo por cima da lista: o resultado do pedido vê-se mesmo com a
          // lista de planos deslocada para o botão que foi tocado.
          if (checkout is! CheckoutIdle)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: KeyedSubtree(
                key: const Key('plansCheckoutStatus'),
                child: CheckoutStatusView(state: checkout),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(subscriptionPlansProvider);
                await ref.read(subscriptionPlansProvider.future);
              },
              child: AsyncValueView<List<SubscriptionPlan>>(
                value: plans,
                onRetry: () => ref.invalidate(subscriptionPlansProvider),
                isEmpty: (list) => !list.any((p) => p.active),
                emptyBuilder:
                    (context) => ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        EmptyState(
                          icon: Icons.sell_outlined,
                          title: l10n.subscription_plans_empty_title,
                          description: l10n.subscription_plans_empty_message,
                        ),
                      ],
                    ),
                dataBuilder: (context, list) {
                  final active = list.where((p) => p.active).toList();
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      Text(
                        l10n.subscription_plans_intro,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.of(context).muted,
                        ),
                      ),
                      for (final plan in active) ...[
                        const SizedBox(height: AppSpacing.md),
                        PlanCard(
                          plan: plan,
                          busy: submitting,
                          onChoose: () => choose(plan),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
