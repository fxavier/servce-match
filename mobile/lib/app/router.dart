import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/models/app_user.dart';
import '../core/auth/models/auth_state.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/register_screen.dart';
import '../shared/widgets/brand_splash.dart';
import 'app_shell.dart';
import 'feature_registry.dart';
import 'feature_routes.dart';
import 'route_paths.dart';

AppUser? _userOf(AuthState state) =>
    state is AuthStateAuthenticated ? state.user : null;

/// O que um visitante pode ver: os separadores (os privados mostram o convite
/// para entrar), o catálogo, as páginas informativas e o assistente de pedido
/// (o login só é pedido ao publicar). Tudo o resto exige sessão.
bool _isPublic(String location, List<ShellTab> tabs) =>
    tabs.any((tab) => tab.rootPath == location) ||
    location == registerPath ||
    location == newRequestRoutePath ||
    location == searchRoutePath ||
    location == searchCategoriesRoutePath ||
    location.startsWith('/providers/') ||
    location.startsWith(infoPathPrefix);

/// Router da app. Só conhece o ciclo de sessão (`/splash`, `/login`); tudo o
/// resto — separadores e ecrãs por cima do shell — vem do registo de
/// features (`feature_registry.dart`).
///
/// Entrar e renovar o token **mantêm** a instância (e o ecrã aberto). Só é
/// recriada, voltando à raiz, quando a sessão termina, muda de utilizador ou
/// os separadores são outros (perfil).
final goRouterProvider = Provider<GoRouter>((ref) {
  final initialAuth = ref.read(authControllerProvider);
  final registry = ref.watch(featureRegistryProvider);
  final rootKey = GlobalKey<NavigatorState>();
  final role = ShellRole.of(_userOf(initialAuth));
  final refresh = ValueNotifier(0);

  ref.listen(authControllerProvider, (previous, next) {
    final before = previous == null ? null : _userOf(previous);
    final after = _userOf(next);
    if (ShellRole.of(after) != role ||
        (before != null && before.subject != after?.subject)) {
      ref.invalidateSelf();
    } else if (previous is AuthStateUnknown) {
      // Sai do splash. Ao entrar quem navega é o `LoginScreen`: um refresh
      // em simultâneo repunha o login que ele acabou de fechar.
      refresh.value++;
    }
  });

  final tabs = tabsFor(role, registry);

  return GoRouter(
    navigatorKey: rootKey,
    // Sessão expirada: explica-se no login; terminar sessão volta ao Início.
    initialLocation: switch (initialAuth) {
      AuthStateUnauthenticated(
        reason: AuthUnauthenticatedReason.sessionExpired,
      ) =>
        loginPath,
      _ => '/splash',
    },
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      // Catálogo do design system: só em debug, acessível sem sessão.
      if (kDebugMode && location == designSystemRoutePath) return null;
      switch (authState) {
        case AuthStateUnknown():
          return location == '/splash' ? null : '/splash';
        case AuthStateUnauthenticated():
          if (location == '/splash') return homePath;
          if (location == loginPath || _isPublic(location, tabs)) return null;
          return Uri(
            path: loginPath,
            queryParameters: {'from': state.uri.toString()},
          ).toString();
        case AuthStateAuthenticated():
          if (location == '/splash') return homePath;
          if (location == loginPath) {
            return state.uri.queryParameters['from'] ?? homePath;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        // Enquanto o AuthController restaura a sessão do secure storage.
        builder: (context, state) => const BrandSplash(),
      ),
      GoRoute(
        path: loginPath,
        builder:
            (context, state) =>
                LoginScreen(returnTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: registerPath,
        builder: (context, state) => const RegisterScreen(),
      ),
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
