import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/models/app_user.dart';
import '../l10n/generated/app_localizations.dart';

/// Perfil que determina os separadores do shell. Mesmo critério da Home:
/// com os dois perfis, prevalece o de cliente (só prestador → prestador).
enum ShellRole {
  customer,
  provider;

  static ShellRole of(AppUser? user) =>
      (user?.isProvider ?? false) && !(user?.isCustomer ?? false)
          ? ShellRole.provider
          : ShellRole.customer;
}

/// Rotas de um ecrã por cima do shell recebem a chave do navegador raiz
/// (`parentNavigatorKey`); o router cria uma nova por instância, por isso
/// chega aqui por argumento.
typedef RootRoutesBuilder =
    List<RouteBase> Function(GlobalKey<NavigatorState> rootKey);

List<RouteBase> _noRoutes(GlobalKey<NavigatorState> rootKey) => const [];

/// Um separador da barra de navegação inferior, declarado pela feature dona.
///
/// O router só cria um ramo (e o shell só mostra um destino) para os
/// separadores que as features registam — nunca há separadores vazios.
class ShellTab {
  const ShellTab({
    required this.feature,
    required this.id,
    required this.roles,
    required this.order,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.rootPath,
    required this.routes,
    this.keyName,
  });

  /// Nome da feature dona (`home`, `chat`, …); entra na chave do destino.
  final String feature;

  /// Identificador do separador dentro da feature (`orders`, `inbox`, …).
  final String id;

  /// Perfis em que o separador aparece.
  final Set<ShellRole> roles;

  /// Posição na barra (crescente). Início 0 · … · Conta 100.
  final int order;

  final String Function(AppLocalizations l10n) label;
  final IconData icon;
  final IconData selectedIcon;

  /// Caminho da raiz do ramo.
  final String rootPath;

  /// Rotas do ramo (a primeira é a raiz; sub-rotas ficam dentro do ramo e
  /// mantêm a barra visível).
  final List<RouteBase> routes;

  /// Chave do destino quando tem de ser estável por compatibilidade
  /// (`navHome`, `navAccount`); por omissão `nav_<feature>_<id>`.
  final String? keyName;

  Key get navKey => Key(keyName ?? 'nav_${feature}_$id');
}

/// O que uma feature contribui para a navegação: rotas por cima do shell e
/// zero ou mais separadores. Cada `lib/features/<f>/<f>_routes.dart` exporta
/// um valor destes; `feature_registry.dart` junta-os.
class FeatureRoutes {
  const FeatureRoutes({this.routes = _noRoutes, this.tabs = const []});

  /// Sem rotas nem separadores (feature ainda por implementar).
  static const empty = FeatureRoutes();

  /// Ecrãs em ecrã inteiro, por cima da barra (`parentNavigatorKey: root`).
  final RootRoutesBuilder routes;

  final List<ShellTab> tabs;
}

/// Separadores de [role] pela ordem de apresentação.
List<ShellTab> tabsFor(ShellRole role, Iterable<FeatureRoutes> registry) {
  final tabs = [
    for (final feature in registry)
      for (final tab in feature.tabs)
        if (tab.roles.contains(role)) tab,
  ]..sort((a, b) => a.order.compareTo(b.order));
  return tabs;
}
