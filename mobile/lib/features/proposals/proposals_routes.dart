import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/proposals_screen.dart';

/// Propostas recebidas por um pedido (deep link, ADR-0008).
final proposalsRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: proposalsRoutePattern,
          builder:
              (context, state) => ProposalsScreen(
                requestId: state.pathParameters['requestId']!,
              ),
        ),
      ],
);
