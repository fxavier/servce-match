import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/feature_registry.dart';
import 'package:mobile/app/feature_routes.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/features/account/account_routes.dart';
import 'package:mobile/features/home/home_routes.dart';

import '../widget_helpers/pump_router_app.dart';

List<String> _labels(WidgetTester tester) => [
  for (final d in tester.widgetList<NavigationDestination>(
    find.byType(NavigationDestination),
  ))
    d.label,
];

/// Registo de teste com todos os separadores previstos para as lanes.
List<FeatureRoutes> _fullRegistry() => [
  homeRoutes,
  accountRoutes,
  fakeTabFeature(
    feature: 'customer_flow',
    id: 'orders',
    roles: {ShellRole.customer},
    order: 10,
    label: 'Pedidos',
  ),
  fakeTabFeature(
    feature: 'chat',
    id: 'conversations',
    roles: {ShellRole.customer},
    order: 20,
    label: 'Conversas',
  ),
  fakeTabFeature(
    feature: 'provider_work',
    id: 'inbox',
    roles: {ShellRole.provider},
    order: 10,
    label: 'Pedidos',
  ),
  fakeTabFeature(
    feature: 'provider_work',
    id: 'proposals',
    roles: {ShellRole.provider},
    order: 20,
    label: 'Propostas',
  ),
];

void main() {
  // O registo real cresce com as lanes: verifica invariantes, não a lista
  // de hoje. Início primeiro, Conta por último, um destino por separador
  // registado para o perfil.
  void expectRealShell(WidgetTester tester, ShellRole role) {
    final labels = _labels(tester);
    expect(labels, hasLength(tabsFor(role, featureRegistry).length));
    expect(labels.toSet(), hasLength(labels.length));
    expect(labels.last, 'Conta');
    expect(find.byKey(const Key('navHome')), findsOneWidget);
    expect(find.byKey(const Key('navAccount')), findsOneWidget);
  }

  testWidgets('registo real, cliente: Início primeiro, Conta no fim', (
    tester,
  ) async {
    await pumpRouterApp(tester, {UserRole.customer});
    expect(_labels(tester).first, 'Início');
    expectRealShell(tester, ShellRole.customer);
  });

  testWidgets('registo real, prestador: Painel primeiro, sem rede real', (
    tester,
  ) async {
    final network = HermeticNetwork();
    await pumpRouterApp(tester, {UserRole.provider}, network: network);
    expect(_labels(tester).first, 'Painel');
    expectRealShell(tester, ShellRole.provider);
    // O painel pede a subscrição, mas ao adaptador falso: nada sai.
    expect(network.requests, isNotEmpty);
    expect(
      network.requests.map((r) => r.uri.host).toSet(),
      {'hermetic.invalid'},
    );
  });

  testWidgets('cliente: Início · Pedidos · Conversas · Conta', (tester) async {
    await pumpRouterApp(tester, {UserRole.customer}, registry: _fullRegistry());
    expect(_labels(tester), ['Início', 'Pedidos', 'Conversas', 'Conta']);
    expect(find.byKey(const Key('nav_customer_flow_orders')), findsOneWidget);
    expect(find.byKey(const Key('nav_chat_conversations')), findsOneWidget);
  });

  testWidgets('prestador: Painel · Pedidos · Propostas · Conta', (
    tester,
  ) async {
    await pumpRouterApp(tester, {UserRole.provider}, registry: _fullRegistry());
    expect(_labels(tester), ['Painel', 'Pedidos', 'Propostas', 'Conta']);
    expect(find.byKey(const Key('nav_provider_work_inbox')), findsOneWidget);
    expect(
      find.byKey(const Key('nav_provider_work_proposals')),
      findsOneWidget,
    );
  });

  testWidgets('os dois perfis: prevalece o de cliente (regra atual)', (
    tester,
  ) async {
    await pumpRouterApp(tester, {
      UserRole.customer,
      UserRole.provider,
    }, registry: _fullRegistry());
    expect(_labels(tester), ['Início', 'Pedidos', 'Conversas', 'Conta']);
  });

  testWidgets('tocar num separador de uma feature mostra o seu ecrã', (
    tester,
  ) async {
    await pumpRouterApp(tester, {UserRole.customer}, registry: _fullRegistry());
    await tester.tap(find.byKey(const Key('nav_chat_conversations')));
    await tester.pumpAndSettle();
    expect(find.text('ecrã Conversas'), findsOneWidget);
  });

  test('um separador só aparece se a feature o registou (sem vazios)', () {
    final registry = [homeRoutes, accountRoutes, FeatureRoutes.empty];
    expect(tabsFor(ShellRole.customer, registry).map((t) => t.feature), [
      'home',
      'account',
    ]);
    expect(tabsFor(ShellRole.provider, registry).map((t) => t.feature), [
      'home',
      'account',
    ]);
    expect(featureRegistry, isNotEmpty);
  });
}
