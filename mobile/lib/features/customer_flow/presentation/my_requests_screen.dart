import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/status_badge.dart';
import 'my_requests_providers.dart';

/// Estados filtráveis, pela ordem do web (`MyRequestsPage`); `null` = todos.
const _filterOptions = <RequestStatus?>[
  null,
  RequestStatus.draft,
  RequestStatus.published,
  RequestStatus.inNegotiation,
  RequestStatus.confirmed,
  RequestStatus.inProgress,
  RequestStatus.completed,
  RequestStatus.cancelled,
];

String _filterLabel(AppLocalizations l10n, RequestStatus? status) =>
    switch (status) {
      null => l10n.customer_flow_filter_all,
      RequestStatus.draft => l10n.requestStatusDraft,
      RequestStatus.published => l10n.requestStatusPublished,
      RequestStatus.inNegotiation => l10n.requestStatusInNegotiation,
      RequestStatus.confirmed => l10n.requestStatusConfirmed,
      RequestStatus.inProgress => l10n.requestStatusInProgress,
      RequestStatus.completed => l10n.requestStatusCompleted,
      RequestStatus.cancelled => l10n.requestStatusCancelled,
      RequestStatus.unknown => l10n.commonStatusUnknown,
    };

/// "Os meus pedidos" (separador do cliente): filtro por estado, lista por
/// cursor e acesso às propostas de cada pedido.
class MyRequestsScreen extends ConsumerWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(myRequestsStatusProvider);
    final requests = ref.watch(myRequestsProvider(status));

    final filter = Semantics(
      container: true,
      label: l10n.customer_flow_filter_label,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedChoice<RequestStatus?>(
          options: _filterOptions,
          selected: status,
          labelOf: (option) => _filterLabel(l10n, option),
          optionKeyOf: (option) => Key('requestFilter_${option?.wireValue}'),
          onChanged:
              (option) =>
                  ref.read(myRequestsStatusProvider.notifier).state = option,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.customer_flow_my_requests_title),
        actions: [
          IconButton(
            key: const Key('newRequestAction'),
            tooltip: l10n.customer_flow_new_request_action,
            constraints: const BoxConstraints.tightFor(
              width: AppSizes.touchTarget,
              height: AppSizes.touchTarget,
            ),
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push(newRequestPath()),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: PaginatedListView<ServiceRequest>(
              controller: requests,
              headers: [filter],
              itemBuilder:
                  (context, request, _) => _RequestCard(
                    request: request,
                    onTap: () async {
                      await context.push(proposalsRoutePath(request.id));
                      // O estado do pedido pode ter mudado (proposta aceite).
                      await requests.refresh();
                    },
                  ),
              empty:
                  status == null
                      ? EmptyState(
                        title: l10n.customer_flow_empty_title,
                        description: l10n.customer_flow_empty_message,
                        action: AppButton(
                          key: const Key('emptyNewRequest'),
                          label: l10n.customer_flow_empty_cta,
                          onPressed: () => context.push(newRequestPath()),
                        ),
                      )
                      : EmptyState(
                        title: l10n.customer_flow_empty_filtered_title,
                        description: l10n.customer_flow_empty_filtered_message,
                        action: AppButton(
                          key: const Key('emptyShowAll'),
                          label: l10n.customer_flow_empty_filtered_cta,
                          variant: AppButtonVariant.outline,
                          onPressed:
                              () =>
                                  ref
                                      .read(myRequestsStatusProvider.notifier)
                                      .state = null,
                        ),
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.onTap});

  final ServiceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final count = request.proposalCount;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(request.title, style: text.titleMedium)),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.request(l10n, request.status),
            ],
          ),
          if (request.category != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              request.category!.name,
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (count != null)
                Text(l10n.proposalsCountLabel(count), style: text.labelLarge),
              EyebrowText(
                l10n.customer_flow_request_created(
                  formatDateTime(request.createdAt),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
