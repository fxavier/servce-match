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
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/urgency_label.dart';
import '../domain/zone.dart';
import 'provider_gate.dart';
import 'provider_work_providers.dart';

/// Separador "Pedidos" do prestador: pedidos elegíveis (`listProviderInbox`),
/// paginados por cursor, com pull-to-refresh. Um `403` mostra o estado de
/// *gating*, não um erro.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.provider_work_inbox_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: PaginatedListView<ServiceRequest>(
              controller: ref.watch(providerInboxProvider),
              itemBuilder:
                  (context, request, _) => InboxRequestCard(request: request),
              errorBuilder:
                  (context, error, retry) => providerErrorView(
                    error,
                    retry,
                    onGateReturn: () => ref.invalidate(providerInboxProvider),
                  ),
              empty: EmptyState(
                title: l10n.provider_work_inbox_empty_title,
                description: l10n.provider_work_inbox_empty_message,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão de um pedido elegível: título, categoria, zona, urgência e hora de
/// publicação (Africa/Maputo). Toda a área é o alvo de toque.
class InboxRequestCard extends ConsumerWidget {
  const InboxRequestCard({required this.request, super.key});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final muted = text.bodyMedium?.copyWith(color: colors.muted);
    final zone =
        zoneLabel(
          request.address,
          districts: ref.watch(districtNamesProvider),
          provinces: ref.watch(provinceNamesProvider),
        ) ??
        l10n.provider_work_zone_unknown;
    final urgency = request.urgency;
    final published = request.publishedAt ?? request.createdAt;

    return AppCard(
      onTap: () => context.push(providerRequestPath(request.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (request.category != null)
                Expanded(child: EyebrowText(request.category!.name))
              else
                const Spacer(),
              if (urgency != null && urgency != UrgencyLevel.unknown) ...[
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(
                  label: urgencyLabel(l10n, urgency),
                  tone: switch (urgency) {
                    UrgencyLevel.high || UrgencyLevel.urgent => AppTone.accent,
                    _ => AppTone.neutral,
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(request.title, style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.place_outlined,
                size: AppSizes.iconSm,
                color: colors.muted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(zone, style: muted)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // `proposalCount` é opcional e o servidor pode não o preencher:
          // ausente não é zero, por isso não se mostra.
          EyebrowText(
            [
              l10n.provider_work_published_at(formatDateTime(published)),
              if (request.proposalCount != null)
                l10n.provider_work_proposal_count(request.proposalCount!),
            ].join(' · '),
          ),
        ],
      ),
    );
  }
}
