import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/urgency_label.dart';
import '../domain/zone.dart';
import 'provider_gate.dart';
import 'provider_work_providers.dart';
import 'provider_work_paths.dart';

/// Detalhe de um pedido para o prestador. Mostra a **zona** tal como o
/// servidor a devolve (nunca a morada exata) e leva a "Enviar orçamento".
class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({required this.requestId, super.key});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final request = ref.watch(providerRequestProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.provider_work_detail_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: request.when(
              loading:
                  () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: SkeletonList(),
                  ),
              error:
                  (error, _) => ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      providerErrorView(
                        error,
                        () =>
                            ref.invalidate(providerRequestProvider(requestId)),
                      ),
                    ],
                  ),
              data:
                  (data) => RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(providerRequestProvider(requestId));
                      await ref.read(providerRequestProvider(requestId).future);
                    },
                    child: _Detail(request: data),
                  ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: switch (request.valueOrNull) {
        null => null,
        final r => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child:
                _acceptsProposals(r.status)
                    ? AppButton(
                      key: const Key('sendProposalCta'),
                      label: l10n.provider_work_send_cta,
                      icon: Icons.send_rounded,
                      expand: true,
                      onPressed:
                          () =>
                              context.push(providerSendProposalPath(requestId)),
                    )
                    : Row(
                      key: const Key('requestClosedNotice'),
                      children: [
                        StatusBadge.request(l10n, r.status),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: Text(l10n.provider_work_detail_closed)),
                      ],
                    ),
          ),
        ),
      },
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final zone =
        zoneLabel(
          request.address,
          districts: ref.watch(districtNamesProvider),
          provinces: ref.watch(provinceNamesProvider),
        ) ??
        l10n.provider_work_zone_unknown;
    final urgency = request.urgency;
    final description = request.description;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (request.category != null) EyebrowText(request.category!.name),
        const SizedBox(height: AppSpacing.sm),
        Text(request.title, style: text.headlineSmall),
        if (urgency != null && urgency != UrgencyLevel.unknown) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(
              label:
                  '${l10n.provider_work_detail_urgency}: '
                  '${urgencyLabel(l10n, urgency)}',
              tone: switch (urgency) {
                UrgencyLevel.high || UrgencyLevel.urgent => AppTone.accent,
                _ => AppTone.neutral,
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.place_outlined, color: colors.muted),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EyebrowText(l10n.provider_work_detail_zone),
                    const SizedBox(height: AppSpacing.xs),
                    Text(zone, style: text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.provider_work_detail_zone_note,
                      style: text.bodySmall?.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          EyebrowText(l10n.provider_work_detail_description),
          const SizedBox(height: AppSpacing.sm),
          Text(description, style: text.bodyLarge),
        ],
        if (request.images.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          EyebrowText(l10n.provider_work_detail_photos),
          const SizedBox(height: AppSpacing.sm),
          for (final image in request.images)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _Photo(image: image),
            ),
        ],
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.image});

  final ImageRef image;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).provider_work_detail_photo_label,
      child: ClipRRect(
        borderRadius: AppRadii.mdAll,
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Image.network(
            image.url,
            fit: BoxFit.cover,
            errorBuilder:
                (context, _, _) => ColoredBox(
                  color: colors.surface2,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: colors.muted,
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

/// Espelha o estado do servidor: só um pedido em aberto recebe propostas. Não
/// decide elegibilidade (essa é do servidor, que responde 403/409/422).
bool _acceptsProposals(RequestStatus status) =>
    status == RequestStatus.published || status == RequestStatus.inNegotiation;
