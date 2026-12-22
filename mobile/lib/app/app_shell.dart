import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/models/auth_state.dart';
import '../l10n/generated/app_localizations.dart';

/// Navegação inferior por perfil. Cada separador é um ramo do
/// `StatefulShellRoute`, que preserva o estado (scroll, formulários) ao
/// trocar de separador.
///
/// Só existem separadores com ecrã real (plano §3): Cliente — Início ·
/// Conta; Prestador — Painel · Conta. Pedidos, Conversas e Propostas
/// entram quando a app tiver essas funcionalidades.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = switch (ref.watch(authControllerProvider)) {
      AuthStateAuthenticated(:final user) => user,
      _ => null,
    };
    // Mesmo critério da Home: com os dois perfis, prevalece o de cliente.
    final isProvider = (user?.isProvider ?? false) && !(user?.isCustomer ?? false);

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          // Tocar no separador ativo volta à raiz desse separador.
          shell.goBranch(index, initialLocation: index == shell.currentIndex);
        },
        destinations: [
          NavigationDestination(
            key: const Key('navHome'),
            icon: Icon(isProvider ? Icons.dashboard_outlined : Icons.home_outlined),
            selectedIcon: Icon(isProvider ? Icons.dashboard_rounded : Icons.home_rounded),
            label: isProvider ? l10n.navDashboard : l10n.navHome,
          ),
          NavigationDestination(
            key: const Key('navAccount'),
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.navAccount,
          ),
        ],
      ),
    );
  }
}
