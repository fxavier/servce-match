import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/features/chat/presentation/chat_providers.dart';
import 'package:mobile/features/chat/presentation/conversations_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';
import 'chat_fixtures.dart';

void main() {
  late MockServiMatchApi api;

  setUpAll(() => initializeDateFormatting(kMarketLocale));
  setUp(() => api = MockServiMatchApi());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    final container = ProviderContainer(overrides: chatOverrides(api));
    addTearDown(container.dispose);
    await pumpApp(tester, const ConversationsScreen(), container: container);
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('mostra nome, pedido, pré-visualização, hora e não lidas '
      'como o servidor reporta', (tester) async {
    final semantics = tester.ensureSemantics();
    when(() => api.listConversations(cursor: any(named: 'cursor'))).thenAnswer(
      (_) async => conversationPage([
        conversation('c1', unread: 3, at: DateTime.utc(2020, 3, 4, 8, 5)),
        conversation(
          'c2',
          name: 'Carlos Mondlane',
          title: 'Pintura da sala',
          preview: null,
        ),
      ]),
    );
    await pump(tester);

    expect(find.text('Joana Sitoe'), findsOneWidget);
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(find.text('Posso passar amanhã às 9h.'), findsOneWidget);
    // 08:05 UTC = 10:05 em Maputo, noutro dia: data e não hora.
    expect(find.text('04/03/2020'), findsOneWidget);
    // Contagem exatamente como o servidor a diz; sem badge a 0.
    expect(find.text('3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3 mensagens por ler')), findsOneWidget);
    expect(find.text('Ainda sem mensagens'), findsOneWidget);
    expect(find.textContaining('c1'), findsNothing);
    semantics.dispose();
  });

  testWidgets('sem conversas mostra o estado vazio', (tester) async {
    when(
      () => api.listConversations(cursor: any(named: 'cursor')),
    ).thenAnswer((_) async => conversationPage([]));
    await pump(tester);

    expect(find.text('Ainda não tens conversas'), findsOneWidget);
  });

  testWidgets('offline mostra erro e "Tentar novamente" recupera', (
    tester,
  ) async {
    var calls = 0;
    when(() => api.listConversations(cursor: any(named: 'cursor'))).thenAnswer((
      _,
    ) async {
      if (calls++ == 0) throw offlineError();
      return conversationPage([conversation('c1')]);
    });
    await pump(tester);

    expect(find.text('Tentar novamente'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Joana Sitoe'), findsOneWidget);
  });

  testWidgets('refresh() reordena por atividade em vez de juntar', (
    tester,
  ) async {
    var second = false;
    when(() => api.listConversations(cursor: any(named: 'cursor'))).thenAnswer(
      (_) async => conversationPage(
        second
            ? [
                conversation('c2', name: 'Carlos Mondlane', unread: 1),
                conversation('c1'),
              ]
            : [conversation('c1'), conversation('c2', name: 'Carlos Mondlane')],
      ),
    );
    final container = await pump(tester);
    expect(
      tester.getTopLeft(find.text('Joana Sitoe')).dy <
          tester.getTopLeft(find.text('Carlos Mondlane')).dy,
      isTrue,
    );

    second = true;
    await container.read(conversationsProvider).refresh();
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Carlos Mondlane')).dy <
          tester.getTopLeft(find.text('Joana Sitoe')).dy,
      isTrue,
    );
    expect(find.text('Joana Sitoe'), findsOneWidget);
  });

  test('o provider usa o cliente gerado', () {
    final container = ProviderContainer(overrides: chatOverrides(api));
    addTearDown(container.dispose);
    expect(container.read(serviMatchApiProvider), same(api));
  });
}
