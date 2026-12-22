import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/status_badge.dart';
import 'provider_gate.dart';
import 'provider_work_providers.dart';

/// Separador "Propostas" do prestador (`listMyProposals`): o título do pedido
/// (nunca o identificador), o preço, o estado e as datas.
class MyProposalsScreen extends ConsumerWidget {
  const MyProposalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.provider_work_mine_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: PaginatedListView<Proposal>(
              controller: ref.watch(myProposalsProvider),
              itemBuilder:
                  (context, proposal, _) => MyProposalCard(proposal: proposal),
              errorBuilder:
                  (context, error, retry) => providerErrorView(
                    error,
                    retry,
                    onGateReturn: () => ref.invalidate(myProposalsProvider),
                  ),
              empty: EmptyState(
                title: l10n.provider_work_mine_empty_title,
                description: l10n.provider_work_mine_empty_message,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MyProposalCard extends ConsumerWidget {
  const MyProposalCard({required this.proposal, super.key});

  final Proposal proposal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    // Só o título: esqueleto enquanto carrega, rótulo neutro só se falhar.
    final titleAsync = ref.watch(
      proposalRequestTitleProvider(proposal.requestId),
    );
    final until = proposal.validUntil;

    return AppCard(
      onTap: () => context.push(providerRequestPath(proposal.requestId)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child:
                    titleAsync.isLoading
                        ? const _TitleSkeleton()
                        : Text(
                          titleAsync.valueOrNull?.isNotEmpty ?? false
                              ? titleAsync.value!
                              : l10n.provider_work_mine_request_fallback,
                          style: text.titleMedium,
                        ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.proposal(l10n, proposal.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoneyText(proposal.price, large: true),
          if (proposal.leadTimeDays != null)
            Text(
              l10n.proposalLeadTimeLabel(proposal.leadTimeDays!),
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          const SizedBox(height: AppSpacing.md),
          EyebrowText(
            l10n.provider_work_mine_sent_at(formatDateTime(proposal.createdAt)),
          ),
          if (until != null)
            EyebrowText(
              l10n.provider_work_mine_valid_until(formatDateTime(until)),
            ),
        ],
      ),
    );
  }
}

class _TitleSkeleton extends StatelessWidget {
  const _TitleSkeleton();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FractionallySizedBox(
      widthFactor: 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.of(context).surface2,
          borderRadius: AppRadii.smAll,
        ),
        child: const SizedBox(height: AppSpacing.xl),
      ),
    ),
  );
}
