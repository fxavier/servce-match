import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/subscription_plans_screen.dart';
import 'presentation/subscription_screen.dart';
import 'subscription_paths.dart';

final subscriptionRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: subscriptionPath,
          builder: (context, state) => const SubscriptionScreen(),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: subscriptionPlansPath,
          builder: (context, state) => const SubscriptionPlansScreen(),
        ),
      ],
);
