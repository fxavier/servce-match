import '../../app/route_paths.dart';

/// Caminhos próprios da feature `search` (a base só reserva o do perfil).
const searchPath = '/search';
const searchCategoriesPath = '/search/categories';

/// Pesquisa já filtrada por categoria (`/search?categoryId=…`).
String searchByCategoryPath(String categoryId) =>
    Uri(
      path: searchPath,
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
