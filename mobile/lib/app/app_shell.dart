import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/generated/app_localizations.dart';
import 'feature_routes.dart';

/// Navegação inferior por perfil. Cada separador é um ramo do
/// `StatefulShellRoute`, que preserva o estado (scroll, formulários) ao
/// trocar de separador.
///
/// Os separadores vêm do registo de features (`feature_registry.dart`):
/// só existem os que uma feature registou, pela ordem de [ShellTab.order].
/// O router entrega-os já filtrados pelo perfil do utilizador.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, required this.tabs, super.key});

  final StatefulNavigationShell shell;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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
          for (final tab in tabs)
            NavigationDestination(
              key: tab.navKey,
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label(l10n),
            ),
        ],
      ),
    );
  }
}
