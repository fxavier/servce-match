import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/picker_field.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../regions/data/regions_repository.dart';
import '../data/search_repository.dart';
import '../domain/search_filters.dart';

/// Folha de filtros da pesquisa. Devolve os filtros escolhidos (ou `null`
/// se o utilizador fechar sem aplicar).
abstract final class FiltersSheet {
  static Future<SearchFilters?> show(
    BuildContext context,
    SearchFilters current,
  ) => showModalBottomSheet<SearchFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FiltersBody(initial: current),
  );
}

class _FiltersBody extends ConsumerStatefulWidget {
  const _FiltersBody({required this.initial});

  final SearchFilters initial;

  @override
  ConsumerState<_FiltersBody> createState() => _FiltersBodyState();
}

class _FiltersBodyState extends ConsumerState<_FiltersBody> {
  late SearchFilters _draft = widget.initial;

  static const _ratingOptions = <double?>[null, 4.0, 4.5];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final categories = [
      for (final c
          in ref.watch(searchCategoriesProvider).valueOrNull ??
              const <Category>[])
        if (c.parentId == null && c.active) c,
    ];
    final provinces =
        ref.watch(regionsProvider).valueOrNull ?? const <Province>[];
    final province =
        provinces.where((p) => p.code == _draft.provinceCode).firstOrNull;
    final districts = province?.districts ?? const <District>[];

    String ratingLabel(double? value) => switch (value) {
      null => l10n.search_ratingAny,
      4.5 => l10n.search_rating45,
      _ => l10n.search_rating4,
    };

    Widget section(String label, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: text.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 1,
      builder:
          (context, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.search_filtersTitle,
                        style: text.titleLarge,
                      ),
                    ),
                    TextButton(
                      key: const Key('searchFiltersClear'),
                      onPressed:
                          _draft.activeCount == 0
                              ? null
                              : () => setState(
                                () =>
                                    _draft = SearchFilters(query: _draft.query),
                              ),
                      child: Text(l10n.search_filtersClear),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: PickerField<Category>(
                        label: l10n.search_filterCategory,
                        items: categories,
                        labelOf: (c) => c.name,
                        value:
                            categories
                                .where((c) => c.id == _draft.categoryId)
                                .firstOrNull,
                        onChanged:
                            (c) => setState(
                              () =>
                                  _draft = _draft.copyWith(
                                    categoryId: () => c.id,
                                  ),
                            ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: PickerField<Province>(
                        label: l10n.search_filterProvince,
                        items: provinces,
                        labelOf: (p) => p.name,
                        value: province,
                        onChanged:
                            (p) => setState(
                              () =>
                                  _draft = _draft.copyWith(
                                    provinceCode: () => p.code,
                                    regionCode: () => null,
                                  ),
                            ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      child: PickerField<District>(
                        label: l10n.search_filterDistrict,
                        items: districts,
                        disabledHint: l10n.search_filterDistrictHint,
                        labelOf: (d) => d.name,
                        value:
                            districts
                                .where((d) => d.code == _draft.regionCode)
                                .firstOrNull,
                        onChanged:
                            (d) => setState(
                              () =>
                                  _draft = _draft.copyWith(
                                    regionCode: () => d.code,
                                  ),
                            ),
                      ),
                    ),
                    section(
                      l10n.search_filterMinRating,
                      SegmentedChoice<double?>(
                        options: _ratingOptions,
                        selected: _draft.minRating,
                        labelOf: ratingLabel,
                        optionKeyOf: (v) => Key('searchRating_${v ?? 'any'}'),
                        onChanged:
                            (v) => setState(
                              () =>
                                  _draft = _draft.copyWith(minRating: () => v),
                            ),
                      ),
                    ),
                    section(
                      l10n.search_filterBadges,
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          FilterChip(
                            key: const Key('searchVerified'),
                            label: Text(l10n.search_verified),
                            selected: _draft.verifiedOnly,
                            onSelected:
                                (v) => setState(
                                  () =>
                                      _draft = _draft.copyWith(verifiedOnly: v),
                                ),
                          ),
                          FilterChip(
                            key: const Key('searchPremium'),
                            label: Text(l10n.search_premium),
                            selected: _draft.premiumOnly,
                            onSelected:
                                (v) => setState(
                                  () =>
                                      _draft = _draft.copyWith(premiumOnly: v),
                                ),
                          ),
                        ],
                      ),
                    ),
                    section(
                      l10n.search_sortLabel,
                      SegmentedChoice<SearchSort>(
                        options: SearchSort.values,
                        selected: _draft.sort,
                        labelOf:
                            (s) => switch (s) {
                              SearchSort.relevance => l10n.search_sortRelevance,
                              SearchSort.rating => l10n.search_sortRating,
                            },
                        optionKeyOf: (s) => Key('searchSort_${s.name}'),
                        onChanged:
                            (s) => setState(
                              () => _draft = _draft.copyWith(sort: s),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppButton(
                    key: const Key('searchFiltersApply'),
                    label: l10n.search_filtersApply,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(_draft),
                  ),
                ),
              ),
            ],
          ),
    );
  }
}
