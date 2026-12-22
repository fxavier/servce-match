import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../../shared/widgets/request_status_stepper.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/status_badge.dart';
import 'proposals_providers.dart';

/// Critério de ordenação das propostas (como `ProposalsComparisonList` no web).
enum ProposalSort { price, leadTime, rating }

/// Ordena [items] pelo critério, de forma estável. Só ordena o que já foi
/// carregado: as páginas seguintes entram à medida que se desce.
List<Proposal> sortProposals(List<Proposal> items, ProposalSort sort) {
  int compare(Proposal a, Proposal b) => switch (sort) {
    ProposalSort.price => a.price.amountCents.compareTo(b.price.amountCents),
    // Sem prazo indicado vai para o fim.
    ProposalSort.leadTime => (a.leadTimeDays ?? 1 << 30).compareTo(
      b.leadTimeDays ?? 1 << 30,
    ),
    ProposalSort.rating => (b.providerSummary?.ratingAvg ?? 0).compareTo(
      a.providerSummary?.ratingAvg ?? 0,
    ),
  };
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final entry in indexed) entry.$2];
}

/// Orçamentos de um pedido (`RequestDetailPage` no web): cabeçalho do pedido
/// com o progresso, ordenação, e as propostas — paginadas por cursor à medida
/// que se desce — com "Aceitar" nas que ainda aguardam resposta.
class ProposalsScreen extends ConsumerStatefulWidget {
  const ProposalsScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<ProposalsScreen> createState() => _ProposalsScreenState();
}

class _ProposalsScreenState extends ConsumerState<ProposalsScreen> {
  ProposalSort _sort = ProposalSort.price;

  String get requestId => widget.requestId;

  // A lista de itens do controlador é imutável e nova a cada alteração: serve
  // de chave para não reordenar a cada item construído.
  List<Proposal>? _sortedSource;
  ProposalSort? _sortedBy;
  List<Proposal> _sorted = const [];

  List<Proposal> _sortedItems(List<Proposal> items) {
    if (!identical(items, _sortedSource) || _sortedBy != _sort) {
      _sortedSource = items;
      _sortedBy = _sort;
      _sorted = sortProposals(items, _sort);
    }
    return _sorted;
  }

  Future<void> _accept(Proposal proposal) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmSheet.show(
      context,
      title: l10n.customer_flow_accept_title,
      message: l10n.customer_flow_accept_message,
      confirmLabel: l10n.customer_flow_accept_confirm,
      summary: _AcceptSummary(proposal: proposal),
    );
    if (!confirmed || !mounted) return;
    await ref.read(acceptProposalProvider(requestId).notifier).accept(
      proposal.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final proposals = ref.watch(proposalsProvider(requestId));
    final request = ref.watch(requestDetailProvider(requestId)).valueOrNull;
    final action = ref.watch(acceptProposalProvider(requestId));

    final headers = <Widget>[
      if (request != null) _RequestHeader(request: request),
      if (action.done)
        InlineNotice(
          key: const Key('acceptSuccess'),
          tone: AppTone.success,
          message: l10n.customer_flow_accept_success,
        ),
      if (action.error != null)
        InlineNotice(
          key: const Key('acceptError'),
          title: l10n.customer_flow_accept_failed_title,
          message: problemMessage(l10n, mapProblem(action.error!)),
        ),
      if (proposals.items.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(
            l10n.proposalsCountLabel(
              request?.proposalCount ?? proposals.items.length,
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (proposals.items.length > 1)
          _SortBar(
            selected: _sort,
            onChanged: (value) => setState(() => _sort = value),
          ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.proposalsTitle)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: PaginatedListView<Proposal>(
              controller: proposals,
              headers: headers,
              onRefresh: () async {
                ref.invalidate(requestDetailProvider(requestId));
              },
              itemBuilder: (context, _, index) {
                // Lê o controlador no momento: o item `index` da lista
                // ordenada, nunca de uma cópia desatualizada.
                final proposal = _sortedItems(proposals.items)[index];
                return _ProposalCard(
                  proposal: proposal,
                  busy: action.busy && action.target == proposal.id,
                  canAct: !action.busy,
                  onAccept: () => _accept(proposal),
                );
              },
              empty: EmptyState(
                title: l10n.proposalsEmptyTitle,
                description: l10n.proposalsEmptyMessage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.selected, required this.onChanged});

  final ProposalSort selected;
  final ValueChanged<ProposalSort> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EyebrowText(l10n.customer_flow_sort_label),
        const SizedBox(height: AppSpacing.sm),
        SegmentedChoice<ProposalSort>(
          options: ProposalSort.values,
          selected: selected,
          labelOf:
              (option) => switch (option) {
                ProposalSort.price => l10n.customer_flow_sort_price,
                ProposalSort.leadTime => l10n.customer_flow_sort_lead_time,
                ProposalSort.rating => l10n.customer_flow_sort_rating,
              },
          optionKeyOf: (option) => Key('sort_${option.name}'),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Resumo do que se vai aceitar, mostrado na folha de confirmação.
class _AcceptSummary extends StatelessWidget {
  const _AcceptSummary({required this.proposal});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final muted = text.labelMedium?.copyWith(color: colors.muted);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.customer_flow_accept_summary_provider, style: muted),
          Text(
            proposal.providerSummary?.displayName ??
                l10n.proposalProviderFallback,
            style: text.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.customer_flow_accept_summary_price, style: muted),
          MoneyText(proposal.price, large: true),
          if (proposal.leadTimeDays != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.customer_flow_accept_summary_lead_time, style: muted),
            Text(
              l10n.proposalLeadTimeLabel(proposal.leadTimeDays!),
              style: text.bodyMedium,
            ),
          ],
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
  const _ProposalCard({
    required this.proposal,
    required this.busy,
    required this.canAct,
    required this.onAccept,
  });

  final Proposal proposal;
  final bool busy;
  final bool canAct;
  final VoidCallback onAccept;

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
          if (proposal.status == ProposalStatus.sent) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: Key('accept_${proposal.id}'),
              label: l10n.customer_flow_accept_action,
              expand: true,
              loading: busy,
              onPressed: canAct ? onAccept : null,
            ),
          ],
        ],
      ),
    );
  }
}
