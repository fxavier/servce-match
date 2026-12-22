import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import 'presentation/create_request_screen.dart';

/// Assistente "Publicar um pedido". `?categoryId=` pré-seleciona a categoria
/// (ver `newRequestPath` em `app/route_paths.dart`).
final requestsRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: '/requests/new',
          builder:
              (context, state) => CreateRequestScreen(
                initialCategoryId: state.uri.queryParameters['categoryId'],
              ),
        ),
      ],
);
