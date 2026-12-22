import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../regions/data/regions_repository.dart';
import '../data/search_repository.dart';
import '../domain/search_filters.dart';
import '../search_paths.dart';
import 'filters_sheet.dart';
import '../../../shared/widgets/provider_card.dart';

/// Resultados da pesquisa: a paginação é do servidor; avaliação mínima, selos
/// e ordem aplicam-se ao que já está carregado (o contrato não os tem).
class SearchResultsController extends PaginatedController<ProviderSummary> {
  SearchResultsController({required super.fetchPage, required this.filters});

  SearchFilters filters;

  @override
  List<ProviderSummary> get items => filters.apply(super.items);

  void updateClientFilters(SearchFilters next) {
    filters = next;
    notifyListeners();
  }
}

/// "Encontrar prestadores" (`GET /v1/search/providers`).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({this.initialCategoryId, super.key});

  /// Categoria pré-filtrada (`/search?categoryId=…`).
  final String? initialCategoryId;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late SearchFilters _filters = SearchFilters(
    categoryId: widget.initialCategoryId,
  );
  final _queryController = TextEditingController();
  late SearchResultsController _results = _newResults();
  Object? _loadMoreError;

  SearchResultsController _newResults() {
    final filters = _filters;
    return SearchResultsController(
      fetchPage: (cursor) async {
        try {
          return await ref
              .read(searchRepositoryProvider)
              .searchProviders(
                categoryId: filters.categoryId,
                regionCode: filters.regionCode,
                query: filters.query,
                cursor: cursor,
              );
        } catch (e) {
          // O controlador engole o erro das páginas seguintes; guarda-se para
          // o mostrar (e repetir) quando os filtros escondem tudo.
          if (cursor != null) _loadMoreError = unwrapAppException(e);
          rethrow;
        }
      },
      filters: filters,
    )..addListener(_loadMoreWhenFilteredEmpty);
  }

  /// Se os filtros do cliente escondem tudo o que veio mas há mais páginas,
  /// pede a seguinte em vez de mostrar "vazio" por engano.
  void _loadMoreWhenFilteredEmpty() {
    final c = _results;
    if (c.status == PaginatedStatus.data &&
        c.items.isEmpty &&
        c.hasMore &&
        !c.isLoadingMore &&
        !c.loadMoreFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && c == _results) c.loadMore();
      });
    }
  }

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    if (old.initialCategoryId != widget.initialCategoryId) {
      _apply(_filters.copyWith(categoryId: () => widget.initialCategoryId));
    }
  }

  @override
  void dispose() {
    _results.dispose();
    _queryController.dispose();
    super.dispose();
  }

  void _apply(SearchFilters next) {
    final serverChanged = next.serverKey != _filters.serverKey;
    setState(() {
      _filters = next;
      if (serverChanged) {
        final old = _results;
        _results = _newResults();
        // Depois do frame: a lista ainda escuta o controlador antigo.
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      } else {
        _results.updateClientFilters(next);
      }
    });
  }

  Future<void> _openFilters() async {
    final next = await FiltersSheet.show(context, _filters);
    if (next != null) _apply(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories =
        ref.watch(searchCategoriesProvider).valueOrNull ?? const <Category>[];
    final provinces =
        ref.watch(regionsProvider).valueOrNull ?? const <Province>[];
    final count = _filters.activeCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.search_title),
        actions: [
          IconButton(
            key: const Key('searchCategoriesAction'),
            tooltip: l10n.search_categoriesAction,
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push(searchCategoriesRoutePath),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: PaginatedListView<ProviderSummary>(
                controller: _results,
                headers: [
                  TextField(
                    key: const Key('searchQueryField'),
                    controller: _queryController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.search_hint,
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                    onSubmitted:
                        (value) =>
                            _apply(_filters.copyWith(query: value.trim())),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      key: const Key('searchFiltersButton'),
                      label:
                          count == 0
                              ? l10n.search_filtersButton
                              : l10n.search_filtersButtonCount(count),
                      icon: Icons.tune_rounded,
                      variant: AppButtonVariant.outline,
                      onPressed: _openFilters,
                    ),
                  ),
                  _ActiveFilters(
                    filters: _filters,
                    categories: categories,
                    provinces: provinces,
                    onChanged: _apply,
                  ),
                ],
                itemBuilder:
                    (context, provider, _) => ProviderCard(
                      provider: provider,
                      onTap:
                          () => context.push(
                            providerProfileLocation(
                              provider.id,
                              categoryId: _filters.categoryId,
                            ),
                          ),
                    ),
                empty: ListenableBuilder(
                  listenable: _results,
                  builder: (context, _) {
                    final c = _results;
                    // Os filtros do cliente escondem o que já veio mas há mais
                    // páginas: não é "vazio" (nem se esconde um erro de rede).
                    if (c.hasMore) {
                      if (c.loadMoreFailed) {
                        return ErrorState(
                          error: _loadMoreError ?? const OfflineException(),
                          onRetry: c.loadMore,
                        );
                      }
                      return const SkeletonList();
                    }
                    return EmptyState(
                      icon: Icons.search_off_rounded,
                      title: l10n.search_emptyTitle,
                      description:
                          count > 0 || _filters.query.isNotEmpty
                              ? l10n.search_emptyFiltered
                              : l10n.search_emptyNone,
                      action:
                          count > 0 || _filters.query.isNotEmpty
                              ? AppButton(
                                key: const Key('searchEmptyClear'),
                                label: l10n.search_filtersClear,
                                variant: AppButtonVariant.outline,
                                onPressed: () {
                                  _queryController.clear();
                                  _apply(const SearchFilters());
                                },
                              )
                              : null,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filtros ativos como *chips* removíveis (nomes, nunca ids).
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({
    required this.filters,
    required this.categories,
    required this.provinces,
    required this.onChanged,
  });

  final SearchFilters filters;
  final List<Category> categories;
  final List<Province> provinces;
  final ValueChanged<SearchFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final category =
        categories.where((c) => c.id == filters.categoryId).firstOrNull;
    final district =
        [
          for (final p in provinces) ...p.districts,
        ].where((d) => d.code == filters.regionCode).firstOrNull;

    final chips = <(String, SearchFilters)>[
      if (category != null)
        (category.name, filters.copyWith(categoryId: () => null)),
      if (district != null)
        (
          district.name,
          filters.copyWith(regionCode: () => null, provinceCode: () => null),
        ),
      if (filters.minRating != null)
        (
          filters.minRating == 4.5 ? l10n.search_rating45 : l10n.search_rating4,
          filters.copyWith(minRating: () => null),
        ),
      if (filters.verifiedOnly)
        (l10n.search_verified, filters.copyWith(verifiedOnly: false)),
      if (filters.premiumOnly)
        (l10n.search_premium, filters.copyWith(premiumOnly: false)),
      if (filters.sort == SearchSort.rating)
        (l10n.search_sortRating, filters.copyWith(sort: SearchSort.relevance)),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final (label, without) in chips)
              InputChip(
                label: Text(label),
                deleteButtonTooltipMessage: l10n.search_removeFilter(label),
                onDeleted: () => onChanged(without),
              ),
          ],
        ),
      ),
    );
  }
}
