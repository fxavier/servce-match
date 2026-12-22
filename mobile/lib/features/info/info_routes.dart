import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/faq_screen.dart';
import 'presentation/how_it_works_screen.dart';
import 'presentation/pricing_screen.dart';

/// Páginas informativas públicas. Sobre, Contactos, Termos e Privacidade
/// abrem no site (ver `AccountScreen`).
final infoRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: howItWorksPath,
          builder: (context, state) => const HowItWorksScreen(),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: pricingPath,
          builder: (context, state) => const PricingScreen(),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: faqPath,
          builder: (context, state) => const FaqScreen(),
        ),
      ],
);
