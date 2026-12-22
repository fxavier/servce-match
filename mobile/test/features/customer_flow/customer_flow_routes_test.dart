import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/feature_registry.dart';
import 'package:mobile/app/feature_routes.dart';
import 'package:mobile/core/auth/models/user_role.dart';

import '../../widget_helpers/pump_router_app.dart';

void main() {
  testWidgets('o cliente vê o separador "Pedidos" com "Os meus pedidos"', (
    tester,
  ) async {
    await pumpRouterApp(tester, {UserRole.customer});

    final tab = find.byKey(const Key('nav_customer_flow_requests'));
    expect(tab, findsOneWidget);
    await tester.tap(tab);
    await tester.pumpAndSettle();

    expect(find.text('Os meus pedidos'), findsOneWidget);
    // Rede hermética: sem ligação, o ecrã mostra o estado offline.
    expect(find.text('Sem ligação à internet'), findsOneWidget);
  });

  testWidgets('o prestador não vê o separador do cliente', (tester) async {
    await pumpRouterApp(tester, {UserRole.provider});

    expect(find.byKey(const Key('nav_customer_flow_requests')), findsNothing);
  });

  test('o separador está entre Início e Conta (ordem 10)', () {
    final tabs = tabsFor(ShellRole.customer, featureRegistry);
    final ids = [for (final t in tabs) '${t.feature}/${t.id}'];
    expect(ids.indexOf('customer_flow/requests'), 1);
  });
}
