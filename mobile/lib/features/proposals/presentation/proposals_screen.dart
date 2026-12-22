import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../../shared/widgets/request_status_stepper.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../../shared/widgets/status_badge.dart';
import 'proposals_providers.dart';

/// Orçamentos de um pedido (`RequestDetailPage` no web): cabeçalho do pedido
/// com o progresso, depois as propostas — paginadas por cursor à medida que
/// se desce.
///
/// Aceitar proposta (`POST /v1/proposals/{id}/accept`) é lacuna: o cliente
/// gerado ainda não expõe a operação.
class ProposalsScreen extends ConsumerWidget {
  const ProposalsScreen({required this.requestId, super.key});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final proposals = ref.watch(proposalsProvider(requestId));
    final request = ref.watch(requestDetailProvider(requestId)).valueOrNull;

    final head = <Widget>[
      if (request != null) _RequestHeader(request: request),
      if (proposals.valueOrNull?.items.isNotEmpty ?? false)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          child: Text(
            l10n.proposalsCountLabel(
              request?.proposalCount ?? proposals.requireValue.items.length,
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
    ];

    Widget list(int count, IndexedWidgetBuilder item) => ListView.separated(
      // Sempre rolável: o pull-to-refresh tem de funcionar com pouco conteúdo.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: item,
    );

    final body = proposals.when(
      data: (page) {
        if (page.items.isEmpty) {
          return list(head.length + 1, (context, i) {
            if (i < head.length) return head[i];
            return EmptyState(
              title: l10n.proposalsEmptyTitle,
              description: l10n.proposalsEmptyMessage,
            );
          });
        }
        final controller = ref.read(proposalsProvider(requestId).notifier);
        final more = controller.hasMore ? 1 : 0;
        return list(head.length + page.items.length + more, (context, i) {
          if (i < head.length) return head[i];
          final index = i - head.length;
          if (index == page.items.length) {
            // Construído (lazy) só quando chega perto do fim do ecrã.
            return _LoadMore(
              key: ValueKey(index),
              onShown: controller.loadMore,
            );
          }
          return _ProposalCard(proposal: page.items[index]);
        });
      },
      loading:
          () => list(head.length + 1, (context, i) {
            return i < head.length ? head[i] : const SkeletonList();
          }),
      error:
          (error, _) => list(head.length + 1, (context, i) {
            if (i < head.length) return head[i];
            return ErrorState(
              error: error,
              onRetry: () => ref.invalidate(proposalsProvider(requestId)),
            );
          }),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.proposalsTitle)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(proposalsProvider(requestId));
                ref.invalidate(requestDetailProvider(requestId));
                await ref.read(proposalsProvider(requestId).future);
              },
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestHeader extends StatelessWidget {
  const _RequestHeader({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final muted = text.bodyMedium?.copyWith(color: colors.muted);
    final address = [
      request.address?.line1,
      request.address?.city,
    ].whereType<String>().where((part) => part.isNotEmpty).join(', ');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EyebrowText(l10n.proposalsRequestEyebrow),
          const SizedBox(height: AppSpacing.sm),
          Text(request.title, style: text.headlineSmall),
          if (request.description?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(request.description!, style: muted),
          ],
          const SizedBox(height: AppSpacing.lg),
          RequestStatusStepper(status: request.status),
          const SizedBox(height: AppSpacing.lg),
          if (request.category != null)
            Text(
              l10n.proposalsRequestCategory(request.category!.name),
              style: muted,
            ),
          if (address.isNotEmpty)
            Text(l10n.proposalsRequestAddress(address), style: muted),
        ],
      ),
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({required this.proposal});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final provider = proposal.providerSummary;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  provider?.displayName ?? l10n.proposalProviderFallback,
                  style: text.titleMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.proposal(l10n, proposal.status),
            ],
          ),
          if (provider != null) ...[
            const SizedBox(height: AppSpacing.xs),
            RatingStars(value: provider.ratingAvg, count: provider.ratingCount),
          ],
          if ((provider?.verified ?? false) ||
              (provider?.premiumBadge ?? false)) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (provider!.verified ?? false)
                  StatusBadge(
                    label: l10n.providerVerified,
                    tone: AppTone.signal,
                  ),
                if (provider.premiumBadge ?? false)
                  StatusBadge(
                    label: l10n.providerPremium,
                    tone: AppTone.accent,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          MoneyText(proposal.price, large: true),
          if (proposal.leadTimeDays != null)
            Text(
              l10n.proposalLeadTimeLabel(proposal.leadTimeDays!),
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          if (proposal.description?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.md),
            Text(proposal.description!, style: text.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.md),
          EyebrowText(
            l10n.proposalReceivedAt(formatDateTime(proposal.createdAt)),
          ),
        ],
      ),
    );
  }
}

/// Rodapé da lista: ao aparecer pede a página seguinte.
class _LoadMore extends StatefulWidget {
  const _LoadMore({required this.onShown, super.key});

  final VoidCallback onShown;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onShown());
  }

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: SizedBox.square(
        dimension: AppSizes.spinner,
        child: CircularProgressIndicator(),
      ),
    ),
  );
}
