import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/categories_screen.dart';
import 'presentation/provider_profile_screen.dart';
import 'presentation/search_screen.dart';
import 'search_paths.dart';

/// Pesquisa de prestadores, categorias e perfil público (ecrãs por cima do
/// shell; esta feature não tem separador). `?categoryId=` pré-filtra a
/// pesquisa e segue do perfil para "Pedir orçamento".
final searchRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: searchCategoriesPath,
          builder: (context, state) => const CategoriesScreen(),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: searchPath,
          builder:
              (context, state) => SearchScreen(
                initialCategoryId: state.uri.queryParameters['categoryId'],
              ),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: providerProfileRoutePattern,
          builder:
              (context, state) => ProviderProfileScreen(
                providerId: state.pathParameters['providerId']!,
                categoryId: state.uri.queryParameters['categoryId'],
              ),
        ),
      ],
);
