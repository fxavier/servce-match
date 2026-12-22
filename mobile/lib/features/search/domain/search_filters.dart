import 'package:flutter/foundation.dart';

import '../../../core/network/generated/models/models.dart';

enum SearchSort { relevance, rating }

/// Filtros da pesquisa. `categoryId`, `regionCode` e `query` vão ao servidor;
/// os restantes (avaliação mínima, selos, ordem) o contrato não os tem, por
/// isso aplicam-se aos resultados já carregados (como no web).
@immutable
class SearchFilters {
  const SearchFilters({
    this.categoryId,
    this.provinceCode,
    this.regionCode,
    this.query = '',
    this.minRating,
    this.verifiedOnly = false,
    this.premiumOnly = false,
    this.sort = SearchSort.relevance,
  });

  final String? categoryId;
  final String? provinceCode;

  /// Distrito (P-code); só com distrito há filtro de zona.
  final String? regionCode;
  final String query;
  final double? minRating;
  final bool verifiedOnly;
  final bool premiumOnly;
  final SearchSort sort;

  /// Os que mudam o pedido ao servidor.
  (String?, String?, String) get serverKey => (
    categoryId,
    regionCode,
    query.trim(),
  );

  /// Número de filtros ativos (a pesquisa de texto não conta).
  int get activeCount =>
      [
        categoryId != null,
        regionCode != null,
        minRating != null,
        verifiedOnly,
        premiumOnly,
        sort != SearchSort.relevance,
      ].where((active) => active).length;

  SearchFilters copyWith({
    String? Function()? categoryId,
    String? Function()? provinceCode,
    String? Function()? regionCode,
    String? query,
    double? Function()? minRating,
    bool? verifiedOnly,
    bool? premiumOnly,
    SearchSort? sort,
  }) => SearchFilters(
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    provinceCode: provinceCode != null ? provinceCode() : this.provinceCode,
    regionCode: regionCode != null ? regionCode() : this.regionCode,
    query: query ?? this.query,
    minRating: minRating != null ? minRating() : this.minRating,
    verifiedOnly: verifiedOnly ?? this.verifiedOnly,
    premiumOnly: premiumOnly ?? this.premiumOnly,
    sort: sort ?? this.sort,
  );

  /// Filtros do cliente + ordem sobre [loaded].
  List<ProviderSummary> apply(List<ProviderSummary> loaded) {
    final kept = [
      for (final p in loaded)
        if ((minRating == null || p.ratingAvg >= minRating!) &&
            (!verifiedOnly || (p.verified ?? false)) &&
            (!premiumOnly || (p.premiumBadge ?? false)))
          p,
    ];
    if (sort == SearchSort.rating) {
      // `sort` é estável: empate mantém a ordem de relevância do servidor.
      final indexed = [...kept.indexed];
      indexed.sort((a, b) {
        final byRating = b.$2.ratingAvg.compareTo(a.$2.ratingAvg);
        return byRating != 0 ? byRating : a.$1.compareTo(b.$1);
      });
      return [for (final (_, p) in indexed) p];
    }
    return kept;
  }

  @override
  bool operator ==(Object other) =>
      other is SearchFilters &&
      other.categoryId == categoryId &&
      other.provinceCode == provinceCode &&
      other.regionCode == regionCode &&
      other.query == query &&
      other.minRating == minRating &&
      other.verifiedOnly == verifiedOnly &&
      other.premiumOnly == premiumOnly &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
    categoryId,
    provinceCode,
    regionCode,
    query,
    minRating,
    verifiedOnly,
    premiumOnly,
    sort,
  );
}
