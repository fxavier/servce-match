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

/// `:id` e `:requestId` são o mesmo caminho para o roteador.
String _normalise(String path) => path.replaceAll(RegExp(r':[A-Za-z_]\w*'), ':p');

/// Sobreposição de padrões: em cada segmento, igual ou algum é parâmetro.
bool _overlaps(String a, String b) {
  final sa = a.split('/'), sb = b.split('/');
  if (sa.length != sb.length) return false;
  for (var i = 0; i < sa.length; i++) {
    if (sa[i] != sb[i] && !sa[i].startsWith(':') && !sb[i].startsWith(':')) {
      return false;
    }
  }
  return true;
}

/// Problemas de um registo, na ordem de declaração do router (separadores
/// primeiro, depois as rotas por cima do shell): caminhos repetidos entre
/// features (ignorando nomes de parâmetros) e padrões parametrizados
/// declarados antes de um caminho literal de outra feature que sombreiam.
List<String> registryProblems(
  List<FeatureRoutes> registry,
  GlobalKey<NavigatorState> rootKey,
) {
  final ordered = <(String path, String feature)>[];
  for (final (i, f) in registry.indexed) {
    for (final tab in f.tabs) {
      for (final p in _paths(tab.routes)) {
        ordered.add((p, '#$i'));
      }
    }
  }
  for (final (i, f) in registry.indexed) {
    for (final p in _paths(f.routes(rootKey))) {
      ordered.add((p, '#$i'));
    }
  }
  final problems = <String>[];
  for (var i = 0; i < ordered.length; i++) {
    for (var j = i + 1; j < ordered.length; j++) {
      final (pi, fi) = ordered[i];
      final (pj, fj) = ordered[j];
      if (fi == fj) continue;
      if (_normalise(pi) == _normalise(pj)) {
        problems.add('duplicado: $pi ($fi) e $pj ($fj)');
      } else if (!pj.contains(':') && _overlaps(pi, pj)) {
        problems.add('$pi ($fi) sombreia $pj ($fj)');
      }
    }
  }
  return problems;
}

FeatureRoutes _fake(String path) => FeatureRoutes(
  routes: (key) => [GoRoute(path: path, builder: (_, _) => const SizedBox())],
);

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

  test('o registo real não tem duplicados nem sombreamentos', () {
    expect(registryProblems(featureRegistry, rootKey), isEmpty);
  });

  test('deteta o mesmo caminho com nomes de parâmetro diferentes', () {
    expect(
      registryProblems([
        _fake('/requests/:id'),
        _fake('/requests/:requestId'),
      ], rootKey),
      isNotEmpty,
    );
  });

  test('deteta um padrão que sombreia o literal de outra feature', () {
    expect(
      registryProblems([_fake('/requests/:x'), _fake('/requests/new')], rootKey),
      contains(contains('sombreia')),
    );
    // Literal primeiro (ordem do registo real): sem problema.
    expect(
      registryProblems([_fake('/requests/new'), _fake('/requests/:x')], rootKey),
      isEmpty,
    );
  });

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
        newRequestRoutePath,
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
      expect(newRequestPath(), newRequestRoutePath);
      expect(providerRequestPath('r1'), '/work/requests/r1');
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
