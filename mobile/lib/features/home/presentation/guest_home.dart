import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/brand_splash.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/how_it_works.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/provider_card.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../search/data/search_repository.dart';
import '../../search/search_paths.dart';
import '../../subscription/data/subscription_repository.dart';

/// Ícones do web (`CategoryGrid.tsx`), por `slug`.
const _categoryIcons = {
  'canalizacao': Icons.plumbing_rounded,
  'carpintaria': Icons.carpenter_rounded,
  'climatizacao': Icons.ac_unit_rounded,
  'eletricidade': Icons.bolt_rounded,
  'jardinagem': Icons.yard_rounded,
  'limpezas': Icons.cleaning_services_rounded,
  'mudancas': Icons.local_shipping_rounded,
  'obras-remodelacoes': Icons.construction_rounded,
  'pinturas': Icons.format_paint_rounded,
  'serralharia': Icons.build_rounded,
};

/// Início sem sessão: a landing do web, na versão móvel essencial (só dados
/// públicos). Os números e depoimentos do web ficam de fora.
class GuestHome extends ConsumerWidget {
  const GuestHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    void reload() {
      ref
        ..invalidate(searchCategoriesProvider)
        ..invalidate(featuredProvidersProvider)
        ..invalidate(subscriptionPlansProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: const BrandWordmark(compact: true),
        actions: [
          TextButton(
            key: const Key('guestLoginButton'),
            onPressed: () => context.push(loginPath),
            child: Text(l10n.authLoginButton),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                reload();
                try {
                  await ref.read(searchCategoriesProvider.future);
                } catch (_) {
                  // O erro já aparece na secção.
                }
              },
              child: ListView(
                // Espaço para o FAB não tapar o fim da página.
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxl * 2,
                ),
                children: [
                  EyebrowText(l10n.guestHomeEyebrow, accent: true),
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.guestHomeTitle, style: text.headlineMedium),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.guestHomeMessage,
                    style: text.bodyLarge?.copyWith(color: colors.muted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    key: const Key('searchProvidersButton'),
                    variant: AppButtonVariant.outline,
                    icon: Icons.search_rounded,
                    label: l10n.homeSearchProvidersCta,
                    expand: true,
                    onPressed: () => context.push(searchRoutePath),
                  ),
                  _Section<Category>(
                    eyebrow: l10n.guestHomeCategoriesEyebrow,
                    title: l10n.guestHomeCategoriesTitle,
                    value: ref
                        .watch(searchCategoriesProvider)
                        .whenData(
                          (all) => [
                            for (final c in all)
                              if (c.parentId == null && c.active) c,
                          ],
                        ),
                    onRetry: reload,
                    builder: (items) => _CategoryGrid(categories: items),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  _SectionTitle(
                    eyebrow: l10n.info_howItWorksEyebrow,
                    title: l10n.info_howItWorksHeading,
                  ),
                  const HowItWorks(),
                  _Section<ProviderSummary>(
                    eyebrow: l10n.guestHomeProvidersEyebrow,
                    title: l10n.guestHomeProvidersTitle,
                    value: ref.watch(featuredProvidersProvider),
                    onRetry: reload,
                    builder:
                        (items) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final provider in items)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: ProviderCard(
                                  provider: provider,
                                  onTap:
                                      () => context.push(
                                        providerProfilePath(provider.id),
                                      ),
                                ),
                              ),
                            AppButton(
                              variant: AppButtonVariant.ghost,
                              label: l10n.guestHomeSeeAll,
                              onPressed: () => context.push(searchRoutePath),
                            ),
                          ],
                        ),
                  ),
                  _Section<SubscriptionPlan>(
                    eyebrow: l10n.guestHomePricingEyebrow,
                    title: l10n.guestHomePricingTitle,
                    value: ref
                        .watch(subscriptionPlansProvider)
                        .whenData((all) => all.where((p) => p.active).toList()),
                    onRetry: reload,
                    builder: (items) => _PlansSummary(plans: items),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: AppButton(
        key: const Key('createRequestButton'),
        icon: Icons.add_rounded,
        label: l10n.homeCreateRequestCta,
        onPressed: () => context.push(newRequestPath()),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EyebrowText(eyebrow, accent: true),
        const SizedBox(height: AppSpacing.xs),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
      ],
    ),
  );
}

/// Secção com dados do servidor: esqueleto, erro com repetição, ou nada se a
/// lista vier vazia (um título sem conteúdo não ajuda o visitante).
class _Section<T> extends StatelessWidget {
  const _Section({
    required this.eyebrow,
    required this.title,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final String eyebrow;
  final String title;
  final AsyncValue<List<T>> value;
  final VoidCallback onRetry;
  final Widget Function(List<T> items) builder;

  @override
  Widget build(BuildContext context) {
    if (value.valueOrNull?.isEmpty ?? false) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(eyebrow: eyebrow, title: title),
          value.when(
            data: builder,
            loading: () => const SkeletonList(count: 2),
            error:
                (error, _) => ErrorState(
                  error: unwrapAppException(error),
                  onRetry: onRetry,
                ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    // Uma coluna com texto grande: os nomes não cabem em meia largura.
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 1 : 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: AppCard(
                  key: Key('category_${category.slug}'),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  onTap:
                      () => context.push(searchByCategoryPath(category.id)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTarget,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _categoryIcons[category.slug] ??
                              Icons.handyman_rounded,
                          color: colors.accent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(category.name, style: text.titleSmall),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PlansSummary extends StatelessWidget {
  const _PlansSummary({required this.plans});

  final List<SubscriptionPlan> plans;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final plan in plans)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.md,
                children: [
                  Text(
                    plan.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  MoneyText(plan.price),
                ],
              ),
            ),
          AppButton(
            key: const Key('guestPricingButton'),
            variant: AppButtonVariant.outline,
            label: l10n.guestHomeSeePricing,
            onPressed: () => context.push(pricingPath),
          ),
        ],
      ),
    );
  }
}
