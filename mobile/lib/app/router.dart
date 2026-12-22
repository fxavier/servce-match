import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/models/auth_state.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../shared/widgets/brand_splash.dart';
import 'app_shell.dart';
import 'feature_registry.dart';
import 'feature_routes.dart';
import 'route_paths.dart';

/// Router da app. Só conhece o ciclo de sessão (`/splash`, `/login`); tudo o
/// resto — separadores e ecrãs por cima do shell — vem do registo de
/// features (`feature_registry.dart`).
final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);
  final registry = ref.watch(featureRegistryProvider);
  // Chave nova por instância: o router é recriado quando a sessão muda.
  final rootKey = GlobalKey<NavigatorState>();

  // Os separadores dependem do perfil; o router é recriado quando a sessão
  // muda, por isso o perfil é fixo durante a vida desta instância.
  final role = ShellRole.of(switch (authState) {
    AuthStateAuthenticated(:final user) => user,
    _ => null,
  });
  final tabs = tabsFor(role, registry);

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final location = state.matchedLocation;
      // Catálogo do design system: só em debug, acessível sem sessão.
      if (kDebugMode && location == designSystemRoutePath) return null;
      switch (authState) {
        case AuthStateUnknown():
          return location == '/splash' ? null : '/splash';
        case AuthStateUnauthenticated():
          return location == '/login' ? null : '/login';
        case AuthStateAuthenticated():
          if (location == '/login' || location == '/splash') return homePath;
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        // Enquanto o AuthController restaura a sessão do secure storage.
        builder: (context, state) => const BrandSplash(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, tabs: tabs),
        branches: [
          for (final tab in tabs)
            StatefulShellBranch(
              initialLocation: tab.rootPath,
              routes: tab.routes,
            ),
        ],
      ),
      // Fluxos em ecrã inteiro, por cima da barra de navegação.
      for (final feature in registry) ...feature.routes(rootKey),
    ],
  );
});
