import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import '../../core/network/generated/models/models.dart';
import '../../shared/widgets/sign_in_gate.dart';
import 'presentation/conversations_screen.dart';
import 'presentation/thread_screen.dart';

/// Chat: separador "Conversas" (só cliente — o prestador chega às conversas
/// pelas propostas) e a conversa por cima do shell. Sem separador de
/// prestador: o plano é Painel · Pedidos · Propostas · Conta.
final chatRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: conversationRoutePattern,
          builder: (context, state) {
            // Vindo da lista traz o resumo (nome e pedido para o título); por
            // deep link ou "Conversar" só há o id.
            final summary =
                state.extra is ConversationSummary
                    ? state.extra! as ConversationSummary
                    : null;
            return ThreadScreen(
              conversationId: state.pathParameters['conversationId']!,
              counterpartName: summary?.counterpartName,
              requestTitle: summary?.requestTitle,
            );
          },
        ),
      ],
  tabs: [
    ShellTab(
      feature: 'chat',
      id: 'conversations',
      roles: {ShellRole.customer},
      order: 20,
      label: (l10n) => l10n.chat_tab,
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
      rootPath: conversationsPath,
      routes: [
        GoRoute(
          path: conversationsPath,
          builder:
              (context, state) => SignInGate(
                title: (l10n) => l10n.chat_tab,
                child: const ConversationsScreen(),
              ),
        ),
      ],
    ),
  ],
);
