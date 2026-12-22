import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/account_screen.dart';

/// Separador "Conta", para os dois perfis (sempre o último).
final accountRoutes = FeatureRoutes(
  tabs: [
    ShellTab(
      feature: 'account',
      id: 'account',
      keyName: 'navAccount',
      roles: {ShellRole.customer, ShellRole.provider},
      order: 100,
      label: (l10n) => l10n.navAccount,
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      rootPath: accountPath,
      routes: [
        GoRoute(
          path: accountPath,
          builder: (context, state) => const AccountScreen(),
        ),
      ],
    ),
  ],
);
