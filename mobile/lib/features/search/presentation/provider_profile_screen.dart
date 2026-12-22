import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/route_paths.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../../shared/widgets/searchable_picker_sheet.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../data/search_repository.dart';
import '../../../shared/widgets/provider_card.dart';

String _formatDate(DateTime utc) =>
    DateFormat.yMd(kMarketLocale).format(utc.toUtc().add(kMarketUtcOffset));

/// Perfil público do prestador (`GET /v1/providers/{id}` + avaliações
/// paginadas) com "Pedir orçamento" fixo ao alcance do polegar.
class ProviderProfileScreen extends ConsumerStatefulWidget {
  const ProviderProfileScreen({
    required this.providerId,
    this.categoryId,
    super.key,
  });

  final String providerId;

  /// Categoria que o utilizador estava a pesquisar, se veio da pesquisa.
  final String? categoryId;

  @override
  ConsumerState<ProviderProfileScreen> createState() =>
      _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen> {
  late final PaginatedController<ReviewWithAuthor> _reviews =
      PaginatedController(
        fetchPage:
            (cursor) => ref
                .read(searchRepositoryProvider)
                .listReviews(widget.providerId, cursor: cursor),
      );

  @override
  void dispose() {
    _reviews.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(providerProfileProvider(widget.providerId));
    await _reviews.refresh();
  }

  bool _requesting = false;

  /// A categoria do pedido: a da pesquisa; senão a que o perfil indica pelo
  /// nome (o contrato só devolve nomes), perguntando se forem várias. As
  /// categorias esperam-se (não se descarta a escolha por ainda carregarem);
  /// se não for possível obtê-las, o assistente abre sem categoria e o
  /// utilizador escolhe-a lá. Um segundo toque enquanto decorre é ignorado.
  Future<void> _requestQuote(ProviderProfile profile) async {
    if (_requesting) return;
    _requesting = true;
    try {
      var categoryId = widget.categoryId;
      if (categoryId == null) {
        List<Category> all;
        try {
          all = await ref.read(searchCategoriesProvider.future);
        } catch (_) {
          all = const [];
        }
        if (!mounted) return;
        final matches = [
          for (final c in all)
            if (c.active && profile.categoryNames.contains(c.name)) c,
        ];
        if (matches.length == 1) {
          categoryId = matches.single.id;
        } else if (matches.length > 1) {
          final picked = await SearchablePickerSheet.show<Category>(
            context,
            title: AppLocalizations.of(context).search_chooseCategoryTitle,
            items: matches,
            labelOf: (c) => c.name,
          );
          if (picked == null || !mounted) return;
          categoryId = picked.id;
        }
      }
      if (!mounted) return;
      // Só volta a aceitar toques quando o utilizador regressa do assistente.
      await context.push<void>(newRequestPath(categoryId: categoryId));
    } finally {
      _requesting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(providerProfileProvider(widget.providerId));
    // Aquece as categorias para o "Pedir orçamento".
    ref.watch(searchCategoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.search_providerTitle)),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: profile.when(
                loading: () => const SkeletonList(),
                error:
                    (error, _) => ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        ErrorState(
                          error: error,
                          onRetry:
                              () => ref.invalidate(
                                providerProfileProvider(widget.providerId),
                              ),
                        ),
                      ],
                    ),
                data:
                    (data) => PaginatedListView<ReviewWithAuthor>(
                      controller: _reviews,
                      onRefresh: _refresh,
                      headers: _headers(context, data),
                      itemBuilder:
                          (context, review, _) => _ReviewTile(review: review),
                      empty: EmptyState(
                        icon: Icons.rate_review_outlined,
                        title: l10n.search_reviewsEmptyTitle,
                        description: l10n.search_reviewsEmptyDescription,
                      ),
                    ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar:
          profile.valueOrNull == null
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppButton(
                    key: const Key('searchRequestQuote'),
                    label: l10n.search_requestQuote,
                    icon: Icons.request_quote_outlined,
                    expand: true,
                    onPressed: () => _requestQuote(profile.requireValue),
                  ),
                ),
              ),
    );
  }

  List<Widget> _headers(BuildContext context, ProviderProfile p) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProviderAvatar(
            name: p.displayName,
            imageUrl: p.avatarUrl,
            large: true,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.displayName, style: text.headlineSmall),
                if ((p.headline ?? '').isNotEmpty)
                  Text(
                    p.headline!,
                    style: text.bodyMedium?.copyWith(color: colors.muted),
                  ),
                if ((p.companyName ?? '').isNotEmpty)
                  Text(
                    p.companyName!,
                    style: text.bodySmall?.copyWith(color: colors.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
      ProviderBadges(
        verified: p.verified ?? false,
        premium: p.premiumBadge ?? false,
      ),
      _RatingCard(profile: p),
      _Section(
        title: l10n.search_aboutTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.bio.trim().isEmpty ? l10n.search_noBio : p.bio,
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
            if (p.categoryNames.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final name in p.categoryNames) Chip(label: Text(name)),
                ],
              ),
            ],
          ],
        ),
      ),
      if (p.zones.isNotEmpty)
        _Section(
          title: l10n.search_zonesTitle,
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              for (final zone in p.zones)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: AppSizes.iconSm,
                      color: colors.muted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        zone.label,
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      if (p.portfolioImageUrls.isNotEmpty)
        _Section(
          title: l10n.search_portfolioTitle,
          child: SizedBox(
            height: AppSizes.iconLg * 4,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: p.portfolioImageUrls.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder:
                  (_, i) => ClipRRect(
                    borderRadius: AppRadii.mdAll,
                    child: Image.network(
                      p.portfolioImageUrls[i],
                      width: AppSizes.iconLg * 5,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder:
                          (_, _, _) => SizedBox(
                            width: AppSizes.iconLg * 5,
                            child: ColoredBox(color: colors.surface2),
                          ),
                    ),
                  ),
            ),
          ),
        ),
      Text(l10n.search_reviewsTitle(p.ratingCount), style: text.titleLarge),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      child,
    ],
  );
}

/// Média, distribuição por estrelas e antiguidade.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.profile});

  final ProviderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final d = profile.ratingDistribution;
    final rows = [
      (5, d.fiveStars),
      (4, d.fourStars),
      (3, d.threeStars),
      (2, d.twoStars),
      (1, d.oneStar),
    ];
    final total = rows.fold<int>(0, (sum, row) => sum + row.$2);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (profile.ratingCount > 0)
            RatingStars(value: profile.ratingAvg, count: profile.ratingCount)
          else
            Text(
              l10n.search_noReviewsYet,
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          if (total > 0) ...[
            const SizedBox(height: AppSpacing.md),
            for (final (stars, count) in rows)
              Semantics(
                label: l10n.search_distributionRow(stars, count),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: [
                      SizedBox(
                        width: AppSpacing.lg,
                        child: Text('$stars', style: text.bodySmall),
                      ),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: count / total,
                          minHeight: AppSpacing.sm,
                          borderRadius: AppRadii.smAll,
                          color: colors.accent,
                          backgroundColor: colors.surface2,
                        ),
                      ),
                      SizedBox(
                        width: AppSpacing.xxxl,
                        child: Text(
                          '$count',
                          style: text.bodySmall,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          EyebrowText(
            l10n.search_memberSince(_formatDate(profile.memberSince)),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final ReviewWithAuthor review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(review.authorName, style: text.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          RatingStars(value: review.rating.toDouble()),
          const SizedBox(height: AppSpacing.xs),
          EyebrowText(_formatDate(review.createdAt)),
          if ((review.comment ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              review.comment!,
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          ],
          if ((review.providerResponse ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface2,
                borderRadius: AppRadii.smAll,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.search_providerResponse, style: text.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      review.providerResponse!,
                      style: text.bodySmall?.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
