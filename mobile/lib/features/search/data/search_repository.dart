import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/pagination/paginated_controller.dart';

/// Tamanho das páginas de pesquisa e de avaliações.
const searchPageSize = 20;
const reviewsPageSize = 10;

/// Leituras públicas do catálogo de prestadores (sem token).
class SearchRepository {
  SearchRepository(this._ref);

  final Ref _ref;

  /// `GET /v1/search/providers`: só `categoryId`, `regionCode` (distrito) e
  /// `q` existem no contrato.
  Future<PageResult<ProviderSummary>> searchProviders({
    String? categoryId,
    String? regionCode,
    String? query,
    String? cursor,
  }) async {
    final text = query?.trim();
    final page = await _ref
        .read(serviMatchApiProvider)
        .searchProviders(
          categoryId: categoryId,
          regionCode: regionCode,
          q: text == null || text.isEmpty ? null : text,
          limit: searchPageSize,
          cursor: cursor,
        );
    return PageResult(items: page.items, nextCursor: page.page.nextCursor);
  }

  Future<ProviderProfile> getProvider(String providerId) =>
      _ref.read(serviMatchApiProvider).getProvider(providerId);

  Future<PageResult<ReviewWithAuthor>> listReviews(
    String providerId, {
    String? cursor,
  }) async {
    final page = await _ref
        .read(serviMatchApiProvider)
        .listProviderReviews(
          providerId,
          limit: reviewsPageSize,
          cursor: cursor,
        );
    return PageResult(items: page.items, nextCursor: page.page.nextCursor);
  }

  Future<List<Category>> listCategories() =>
      _ref.read(serviMatchApiProvider).listCategories();
}

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref),
);

/// Todas as categorias (raízes e subcategorias).
final searchCategoriesProvider = FutureProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(searchRepositoryProvider).listCategories(),
);

final providerProfileProvider = FutureProvider.autoDispose
    .family<ProviderProfile, String>(
      (ref, id) => ref.watch(searchRepositoryProvider).getProvider(id),
    );

/// Primeiros resultados da pesquisa sem filtros, como `featured` do web.
final featuredProvidersProvider =
    FutureProvider.autoDispose<List<ProviderSummary>>((ref) async {
      final page = await ref.watch(searchRepositoryProvider).searchProviders();
      return page.items.take(4).toList();
    });
