import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../data/search_repository.dart';
import '../search_paths.dart';

/// Categorias (`GET /v1/categories`); cada uma abre a pesquisa já filtrada.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final categories = ref.watch(searchCategoriesProvider);

    Future<void> refresh() async {
      ref.invalidate(searchCategoriesProvider);
      try {
        await ref.read(searchCategoriesProvider.future);
      } catch (_) {
        // O erro já aparece no ecrã (ErrorState).
      }
    }

    Widget body() => categories.when(
      loading: () => const SkeletonList(),
      error:
          (error, _) => ErrorState(
            error: error,
            onRetry: () => ref.invalidate(searchCategoriesProvider),
          ),
      data: (all) {
        final roots = [
          for (final c in all)
            if (c.parentId == null && c.active) c,
        ];
        if (roots.isEmpty) {
          return EmptyState(
            icon: Icons.category_outlined,
            title: l10n.search_categoriesEmptyTitle,
            description: l10n.search_categoriesEmptyDescription,
            action: AppButton(
              label: l10n.commonRetry,
              variant: AppButtonVariant.outline,
              onPressed: () => ref.invalidate(searchCategoriesProvider),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.search_categoriesIntro,
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
            for (final root in roots) ...[
              const SizedBox(height: AppSpacing.md),
              _CategoryCard(
                category: root,
                children: [
                  for (final c in all)
                    if (c.parentId == root.id && c.active) c,
                ],
              ),
            ],
          ],
        );
      },
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.search_categoriesTitle)),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [body()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.children});

  final Category category;
  final List<Category> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return AppCard(
      onTap: () => context.push(searchByCategoryPath(category.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  label: l10n.search_categoriesSeeProviders(category.name),
                  excludeSemantics: true,
                  child: Text(category.name, style: text.titleMedium),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.muted),
            ],
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final child in children)
                  ActionChip(
                    label: Text(child.name),
                    onPressed:
                        () => context.push(searchByCategoryPath(child.id)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
