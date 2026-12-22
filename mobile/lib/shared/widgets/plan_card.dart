import 'package:flutter/material.dart';

import '../../core/network/generated/models/models.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'money_text.dart';

/// Rótulo pt do intervalo de cobrança; nunca o valor cru do enum.
String planIntervalLabel(AppLocalizations l10n, PlanInterval interval) =>
    switch (interval) {
      PlanInterval.monthly => l10n.subscription_interval_monthly,
      PlanInterval.unknown => l10n.subscription_interval_unknown,
    };

/// Cartão de um plano: nome, preço por intervalo e o que inclui, tal como o
/// contrato o descreve (limites, destaque, selo). Sem [onChoose] é só
/// informativo (preços para visitantes).
class PlanCard extends StatelessWidget {
  const PlanCard({
    required this.plan,
    this.onChoose,
    this.busy = false,
    super.key,
  });

  final SubscriptionPlan plan;
  final VoidCallback? onChoose;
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
          if (onChoose != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              key: Key('choosePlan_${plan.code}'),
              label: l10n.subscription_plan_choose,
              expand: true,
              onPressed: busy ? null : onChoose,
            ),
          ],
        ],
      ),
    );
  }
}
