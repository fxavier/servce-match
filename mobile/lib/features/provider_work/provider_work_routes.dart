import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import 'presentation/inbox_screen.dart';
import 'presentation/my_proposals_screen.dart';
import 'presentation/provider_work_paths.dart';
import 'presentation/request_detail_screen.dart';
import 'presentation/send_proposal_screen.dart';

/// Trabalho do prestador (L4): separadores "Pedidos" (10) e "Propostas" (20),
/// mais o detalhe do pedido e o envio de orçamento por cima do shell. Dono de
/// todo o prefixo `/work/**`.
final providerWorkRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: providerRequestRoutePattern,
          builder:
              (context, state) => RequestDetailScreen(
                requestId: state.pathParameters['requestId']!,
              ),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: providerSendProposalRoutePattern,
          builder:
              (context, state) => SendProposalScreen(
                requestId: state.pathParameters['requestId']!,
              ),
        ),
      ],
  tabs: [
    ShellTab(
      feature: 'provider_work',
      id: 'inbox',
      roles: {ShellRole.provider},
      order: 10,
      label: (l10n) => l10n.provider_work_tab_requests,
      icon: Icons.inbox_outlined,
      selectedIcon: Icons.inbox,
      rootPath: providerInboxPath,
      routes: [
        GoRoute(
          path: providerInboxPath,
          builder: (context, state) => const InboxScreen(),
        ),
      ],
    ),
    ShellTab(
      feature: 'provider_work',
      id: 'proposals',
      roles: {ShellRole.provider},
      order: 20,
      label: (l10n) => l10n.provider_work_tab_proposals,
      icon: Icons.request_quote_outlined,
      selectedIcon: Icons.request_quote,
      rootPath: providerProposalsPath,
      routes: [
        GoRoute(
          path: providerProposalsPath,
          builder: (context, state) => const MyProposalsScreen(),
        ),
      ],
    ),
  ],
);
