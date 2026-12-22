import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/home_screen.dart';

List<RouteBase> _homeBranch() => [
  GoRoute(path: homePath, builder: (context, state) => const HomeScreen()),
];

/// "Início" (cliente) e "Painel" (prestador): mesma raiz, ecrã que se adapta
/// ao perfil. A chave `navHome` mantém-se por compatibilidade.
final homeRoutes = FeatureRoutes(
  tabs: [
    ShellTab(
      feature: 'home',
      id: 'customer',
      keyName: 'navHome',
      roles: {ShellRole.customer},
      order: 0,
      label: (l10n) => l10n.navHome,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      rootPath: homePath,
      routes: _homeBranch(),
    ),
    ShellTab(
      feature: 'home',
      id: 'provider',
      keyName: 'navHome',
      roles: {ShellRole.provider},
      order: 0,
      label: (l10n) => l10n.navDashboard,
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      rootPath: homePath,
      routes: _homeBranch(),
    ),
  ],
);
