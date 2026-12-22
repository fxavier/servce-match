import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/design_system_screen.dart';

/// Catálogo de componentes — só existe em debug.
final debugRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        if (kDebugMode)
          GoRoute(
            path: designSystemRoutePath,
            builder: (context, state) => const DesignSystemScreen(),
          ),
      ],
);
