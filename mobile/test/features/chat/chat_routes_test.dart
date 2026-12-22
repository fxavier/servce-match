import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/features/account/account_routes.dart';
import 'package:mobile/features/chat/chat_routes.dart';
import 'package:mobile/features/home/home_routes.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_router_app.dart';
import 'chat_fixtures.dart';

void main() {
  late MockServiMatchApi api;

  setUpAll(() => initializeDateFormatting(kMarketLocale));
  setUp(() {
    api = MockServiMatchApi();
    when(() => api.listConversations(cursor: any(named: 'cursor'))).thenAnswer(
      (_) async => conversationPage([conversation('c1', unread: 2)]),
    );
    when(
      () => api.listMessages('c1', cursor: any(named: 'cursor')),
    ).thenAnswer((_) async => messagePage([message('m1', 'Bom dia')]));
  });

  testWidgets('o cliente tem o separador Conversas e abre a conversa', (
    tester,
  ) async {
    await pumpRouterApp(
      tester,
      {UserRole.customer},
      registry: [homeRoutes, accountRoutes, chatRoutes],
      overrides: chatOverrides(api),
    );

    await tester.tap(find.byKey(const Key('nav_chat_conversations')));
    await tester.pumpAndSettle();
    expect(find.text('Joana Sitoe'), findsOneWidget);

    await tester.tap(find.text('Joana Sitoe'));
    await tester.pumpAndSettle();
    // Título vindo da lista (nome + pedido) e a mensagem carregada.
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(find.text('Bom dia'), findsOneWidget);
    expect(find.byKey(const Key('chat_composer')), findsOneWidget);
  });

  testWidgets('o prestador não tem separador Conversas', (tester) async {
    await pumpRouterApp(
      tester,
      {UserRole.provider},
      registry: [homeRoutes, accountRoutes, chatRoutes],
      overrides: chatOverrides(api),
    );

    expect(find.byKey(const Key('nav_chat_conversations')), findsNothing);
  });
}
