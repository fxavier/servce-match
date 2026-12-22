import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/subscription_screen.dart';

final subscriptionRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: subscriptionPath,
          builder: (context, state) => const SubscriptionScreen(),
        ),
      ],
);
