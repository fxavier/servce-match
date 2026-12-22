import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import 'checkout_controller.dart';
import 'checkout_status.dart';
import 'payer_form_sheet.dart';
import 'subscription_providers.dart';

/// Rótulo pt do intervalo de cobrança; nunca o valor cru do enum.
String planIntervalLabel(AppLocalizations l10n, PlanInterval interval) =>
    switch (interval) {
      PlanInterval.monthly => l10n.subscription_interval_monthly,
      PlanInterval.unknown => l10n.subscription_interval_unknown,
    };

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

/// Cartão de um plano: nome, preço por intervalo e o que inclui, tal como o
/// contrato o descreve (limites, destaque, selo).
class PlanCard extends StatelessWidget {
  const PlanCard({
    required this.plan,
    required this.onChoose,
    this.busy = false,
    super.key,
  });

  final SubscriptionPlan plan;
  final VoidCallback onChoose;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final maxCategories = plan.maxCategories;
    final maxAreas = plan.maxAreas;

    final features = <String>[
      maxCategories == null
          ? l10n.subscription_plan_categories_unlimited
          : l10n.subscription_plan_categories_max(maxCategories),
      maxAreas == null
          ? l10n.subscription_plan_areas_unlimited
          : l10n.subscription_plan_areas_max(maxAreas),
      if (plan.rankingBoost > 0) l10n.subscription_plan_boost,
      if (plan.hasBadge ?? false) l10n.subscription_plan_badge,
    ];

    return AppCard(
      key: Key('plan_${plan.code}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(plan.name, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          MoneyText(plan.price, large: true),
          Text(
            planIntervalLabel(l10n, plan.interval),
            style: text.bodyMedium?.copyWith(color: colors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final feature in features)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: AppSizes.iconSm,
                    color: colors.toneText(AppTone.success),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(feature, style: text.bodyMedium)),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            key: Key('choosePlan_${plan.code}'),
            label: l10n.subscription_plan_choose,
            expand: true,
            onPressed: busy ? null : onChoose,
          ),
        ],
      ),
    );
  }
}
