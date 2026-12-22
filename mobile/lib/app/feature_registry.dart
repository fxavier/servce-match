import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/account/account_routes.dart';
import '../features/chat/chat_routes.dart';
import '../features/customer_flow/customer_flow_routes.dart';
import '../features/debug/debug_routes.dart';
import '../features/home/home_routes.dart';
import '../features/info/info_routes.dart';
import '../features/proposals/proposals_routes.dart';
import '../features/provider_profile/provider_profile_routes.dart';
import '../features/provider_work/provider_work_routes.dart';
import '../features/requests/requests_routes.dart';
import '../features/search/search_routes.dart';
import '../features/subscription/subscription_routes.dart';
import 'feature_routes.dart';

/// Todas as features que contribuem com rotas ou separadores. O router só
/// compõe a navegação a partir desta lista: acrescentar um ecrã é editar o
/// `<feature>_routes.dart` da feature, nunca `router.dart`.
final List<FeatureRoutes> featureRegistry = [
  // Base primeiro: caminhos literais existentes antes de qualquer padrão
  // parametrizado das lanes (o GoRouter casa por ordem de declaração).
  homeRoutes,
  infoRoutes,
  accountRoutes,
  requestsRoutes,
  proposalsRoutes,
  subscriptionRoutes,
  debugRoutes,
  // Lanes.
  searchRoutes,
  chatRoutes,
  providerProfileRoutes,
  providerWorkRoutes,
  customerFlowRoutes,
];

/// Injetável nos testes (registo falso com separadores de teste).
final featureRegistryProvider = Provider<List<FeatureRoutes>>(
  (ref) => featureRegistry,
);
