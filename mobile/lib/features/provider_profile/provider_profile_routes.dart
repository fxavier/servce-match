import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/provider_profile_screen.dart';

/// Editor do perfil do próprio prestador, por cima do shell. Sem separador:
/// a entrada (Conta/Painel) pede-se à base — ver o relatório da lane.
final providerProfileRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: myProviderProfilePath,
          builder: (context, state) => const ProviderProfileScreen(),
        ),
      ],
);
