import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/feature_registry.dart';
import 'package:mobile/app/feature_routes.dart';
import 'package:mobile/app/route_paths.dart';

/// Caminhos completos (com o prefixo das rotas-mãe) de uma árvore de rotas.
Iterable<String> _paths(
  Iterable<RouteBase> routes, [
  String prefix = '',
]) sync* {
  for (final route in routes) {
    if (route is GoRoute) {
      final full =
          route.path.startsWith('/') ? route.path : '$prefix/${route.path}';
      yield full;
      yield* _paths(route.routes, full);
    }
  }
}

void main() {
  final rootKey = GlobalKey<NavigatorState>();

  // path -> features que o registam
  Map<String, Set<String>> owners() {
    final result = <String, Set<String>>{};
    for (final (i, feature) in featureRegistry.indexed) {
      for (final path in _paths(feature.routes(rootKey))) {
        result.putIfAbsent(path, () => {}).add('#$i:routes');
      }
      for (final tab in feature.tabs) {
        for (final path in _paths(tab.routes)) {
          result.putIfAbsent(path, () => {}).add('#$i:${tab.feature}');
        }
      }
    }
    return result;
  }

  test('nenhum caminho é registado por duas features', () {
    final clashes = owners().entries.where((e) {
      // Os separadores de duas variantes do mesmo perfil partilham o caminho
      // dentro da mesma feature (ex. Início/Painel); duas features não.
      final features = e.value.map((o) => o.split(':').first).toSet();
      return features.length > 1;
    });
    expect(clashes.map((e) => '${e.key} <- ${e.value}'), isEmpty);
  });

  for (final role in ShellRole.values) {
    test('composição para $role: sem caminhos repetidos', () {
      final paths = [
        for (final tab in tabsFor(role, featureRegistry)) ..._paths(tab.routes),
        for (final feature in featureRegistry)
          ..._paths(feature.routes(rootKey)),
      ];
      expect(paths.toSet().length, paths.length, reason: paths.join(', '));
    });

    test('separadores de $role têm ordens distintas', () {
      final orders =
          tabsFor(role, featureRegistry).map((t) => t.order).toList();
      expect(orders.toSet().length, orders.length);
    });
  }

  test('as rotas existentes continuam registadas pelos seus donos', () {
    final all = owners().keys.toSet();
    expect(
      all,
      containsAll([
        homePath,
        accountPath,
        subscriptionPath,
        '/requests/new',
        proposalsRoutePattern,
      ]),
    );
  });

  group('constantes de caminho', () {
    test('formatos', () {
      expect(conversationPath('c1'), '/conversations/c1');
      expect(conversationsPath, '/conversations');
      expect(providerProfilePath('p1'), '/providers/p1');
      expect(bookingPath('b1'), '/bookings/b1');
      expect(myProviderProfilePath, '/me/provider-profile');
      expect(subscriptionPath, '/subscription');
      expect(proposalsRoutePath('r1'), '/requests/r1/proposals');
    });

    test('newRequestPath com e sem categoria', () {
      expect(newRequestPath(), '/requests/new');
      expect(newRequestPath(categoryId: 'a b'), '/requests/new?categoryId=a+b');
    });

    test('os padrões casam com as funções', () {
      expect(
        conversationRoutePattern.replaceFirst(':conversationId', 'x'),
        conversationPath('x'),
      );
      expect(
        providerProfileRoutePattern.replaceFirst(':providerId', 'x'),
        providerProfilePath('x'),
      );
      expect(
        bookingRoutePattern.replaceFirst(':bookingId', 'x'),
        bookingPath('x'),
      );
      expect(
        proposalsRoutePattern.replaceFirst(':requestId', 'x'),
        proposalsRoutePath('x'),
      );
    });
  });
}
