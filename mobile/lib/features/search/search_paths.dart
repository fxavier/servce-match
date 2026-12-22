import '../../app/route_paths.dart';

// Os caminhos `/search` e `/search/categories` vêm da base
// (`searchRoutePath`, `searchCategoriesRoutePath`).

/// Pesquisa já filtrada por categoria (`/search?categoryId=…`).
String searchByCategoryPath(String categoryId) =>
    Uri(
      path: searchRoutePath,
      queryParameters: {'categoryId': categoryId},
    ).toString();

/// Perfil público; [categoryId] (a categoria que o utilizador estava a
/// pesquisar) segue para "Pedir orçamento".
String providerProfileLocation(String providerId, {String? categoryId}) =>
    categoryId == null
        ? providerProfilePath(providerId)
        : Uri(
          path: providerProfilePath(providerId),
          queryParameters: {'categoryId': categoryId},
        ).toString();
