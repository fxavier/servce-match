import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/search/domain/search_filters.dart';

import 'search_fixtures.dart';

void main() {
  test('sem filtros mantém tudo, pela ordem do servidor', () {
    expect(const SearchFilters().apply(searchResults), searchResults);
  });

  test('avaliação mínima e selos aplicam-se aos resultados carregados', () {
    final p = const SearchFilters(minRating: 4.5).apply(searchResults);
    expect(p.map((e) => e.id), ['p1', 'p3']);

    final verified = const SearchFilters(
      verifiedOnly: true,
      premiumOnly: true,
    ).apply(searchResults);
    expect(verified.map((e) => e.id), ['p1']);
  });

  test('ordenar por avaliação é estável e decrescente', () {
    final sorted = const SearchFilters(
      sort: SearchSort.rating,
    ).apply(searchResults);
    expect(sorted.map((e) => e.id), ['p1', 'p3', 'p2']);
  });

  test('só categoria, distrito e texto mudam o pedido ao servidor', () {
    const base = SearchFilters(categoryId: 'c');
    expect(base.copyWith(minRating: () => 4).serverKey, base.serverKey);
    expect(base.copyWith(sort: SearchSort.rating).serverKey, base.serverKey);
    expect(
      base.copyWith(regionCode: () => 'MOZ.011.001').serverKey,
      isNot(base.serverKey),
    );
    expect(base.copyWith(query: ' cano ').serverKey.$3, 'cano');
  });

  test('activeCount conta filtros, não a pesquisa de texto', () {
    expect(const SearchFilters(query: 'x').activeCount, 0);
    expect(
      const SearchFilters(
        categoryId: 'c',
        verifiedOnly: true,
        sort: SearchSort.rating,
      ).activeCount,
      3,
    );
  });
}
