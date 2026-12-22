import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/plan_card.dart';
import '../../subscription/data/subscription_repository.dart';

/// Planos ativos, só para consulta. Preços e limites vêm do servidor (o
/// administrador pode alterá-los, ADR-0019); aqui não há valores fixos.
class PricingScreen extends ConsumerWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.info_pricingTitle)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: AsyncValueView<List<SubscriptionPlan>>(
              value: ref.watch(subscriptionPlansProvider),
              onRetry: () => ref.invalidate(subscriptionPlansProvider),
              dataBuilder: (context, plans) {
                final active = plans.where((p) => p.active).toList();
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Text(
                      l10n.info_pricingIntro,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.of(context).muted,
                      ),
                    ),
                    if (active.isEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      EmptyState(
                        icon: Icons.sell_outlined,
                        title: l10n.info_pricingEmpty,
                      ),
                    ],
                    for (final plan in active) ...[
                      const SizedBox(height: AppSpacing.md),
                      PlanCard(plan: plan),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
