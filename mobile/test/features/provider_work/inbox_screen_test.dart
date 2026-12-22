import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_work/presentation/inbox_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'provider_work_test_kit.dart';

void main() {
  late MockServiMatchApi api;

  setUp(() => api = fakeApi());

  Future<void> pump(WidgetTester tester) =>
      pumpScreen(tester, const InboxScreen(), api);

  testWidgets('lista pedidos com título, categoria, zona, urgência e hora', (
    tester,
  ) async {
    when(() => api.listProviderInbox(cursor: null)).thenAnswer(
      (_) async =>
          ServiceRequestPage(items: [request('r1')], page: const PageMeta()),
    );
    await pump(tester);

    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(find.text('CANALIZAÇÃO'), findsOneWidget);
    expect(find.text('KaMpfumo, Maputo Cidade'), findsOneWidget);
    expect(find.text('Alta'), findsOneWidget);
    // 10:00 UTC = 12:00 em Maputo.
    expect(find.textContaining('01/03/2026'), findsOneWidget);
    expect(find.textContaining('12:00'), findsOneWidget);
    expect(find.textContaining('2 PROPOSTAS'), findsOneWidget);
    // Nunca a morada exata nem o código do distrito.
    expect(find.textContaining('Rua Secreta'), findsNothing);
    expect(find.textContaining('MOZ.011'), findsNothing);
  });

  testWidgets('sem proposalCount do servidor não mostra contagem nenhuma', (
    tester,
  ) async {
    when(() => api.listProviderInbox(cursor: null)).thenAnswer(
      (_) async => ServiceRequestPage(
        items: [request('r1', proposalCount: null)],
        page: const PageMeta(),
      ),
    );
    await pump(tester);

    expect(find.textContaining('Fuga de água'), findsOneWidget);
    expect(find.textContaining('PROPOSTA'), findsNothing);
    expect(find.textContaining('PUBLICADO'), findsOneWidget);
  });

  testWidgets('pagina por cursor', (tester) async {
    when(() => api.listProviderInbox(cursor: null)).thenAnswer(
      (_) async => ServiceRequestPage(
        items: [request('r1', title: 'Primeiro')],
        page: const PageMeta(nextCursor: 'c2'),
      ),
    );
    when(() => api.listProviderInbox(cursor: 'c2')).thenAnswer(
      (_) async => ServiceRequestPage(
        items: [request('r2', title: 'Segundo')],
        page: const PageMeta(),
      ),
    );
    await pump(tester);

    expect(find.text('Primeiro'), findsOneWidget);
    expect(find.text('Segundo'), findsOneWidget);
    verify(() => api.listProviderInbox(cursor: 'c2')).called(1);
  });

  testWidgets('tocar num pedido abre o seu detalhe', (tester) async {
    when(() => api.listProviderInbox(cursor: null)).thenAnswer(
      (_) async =>
          ServiceRequestPage(items: [request('r1')], page: const PageMeta()),
    );
    await pump(tester);

    await tester.tap(find.text('Fuga de água na cozinha'));
    await tester.pumpAndSettle();

    expect(find.text('ecrã pedido r1'), findsOneWidget);
  });

  testWidgets('vazio explica quando aparecem pedidos', (tester) async {
    when(() => api.listProviderInbox(cursor: null)).thenAnswer(
      (_) async => const ServiceRequestPage(items: [], page: PageMeta()),
    );
    await pump(tester);

    expect(find.text('Sem pedidos elegíveis de momento'), findsOneWidget);
  });

  testWidgets(
    '403 de subscrição mostra o estado de gating e leva à subscrição',
    (tester) async {
      when(
        () => api.listProviderInbox(cursor: null),
      ).thenThrow(subscriptionRequired);
      await pump(tester);

      expect(
        find.text('Subscrição inativa ou perfil por aprovar'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver a subscrição'));
      await tester.pumpAndSettle();

      expect(find.text('ecrã subscrição'), findsOneWidget);
    },
  );

  testWidgets('voltar da subscrição refaz o pedido: sem refresh manual', (
    tester,
  ) async {
    var subscribed = false;
    when(() => api.listProviderInbox(cursor: null)).thenAnswer((_) async {
      if (!subscribed) throw subscriptionRequired;
      return ServiceRequestPage(
        items: [request('r1', title: 'Pedido novo')],
        page: const PageMeta(),
      );
    });
    await pump(tester);
    expect(find.byKey(const Key('gateSubscriptionAction')), findsOneWidget);

    await tester.tap(find.byKey(const Key('gateSubscriptionAction')));
    await tester.pumpAndSettle();
    expect(find.text('ecrã subscrição'), findsOneWidget);

    subscribed = true; // o poll chegou a ACTIVE
    GoRouter.of(tester.element(find.text('ecrã subscrição'))).pop();
    await tester.pumpAndSettle();

    expect(find.text('Pedido novo'), findsOneWidget);
    expect(find.byKey(const Key('gateSubscriptionAction')), findsNothing);
  });

  testWidgets('"Tentar novamente" no gate volta a pedir', (tester) async {
    var subscribed = false;
    when(() => api.listProviderInbox(cursor: null)).thenAnswer((_) async {
      if (!subscribed) throw subscriptionRequired;
      return ServiceRequestPage(
        items: [request('r1', title: 'Pedido novo')],
        page: const PageMeta(),
      );
    });
    await pump(tester);
    subscribed = true;
    await tester.tap(find.byKey(const Key('gateRetryAction')));
    await tester.pumpAndSettle();

    expect(find.text('Pedido novo'), findsOneWidget);
  });

  testWidgets('403 de aprovação leva ao perfil', (tester) async {
    when(() => api.listProviderInbox(cursor: null)).thenThrow(notApproved);
    await pump(tester);

    expect(
      find.text('Subscrição inativa ou perfil por aprovar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ver o meu perfil'));
    await tester.pumpAndSettle();

    expect(find.text('ecrã perfil'), findsOneWidget);
  });

  testWidgets('offline mostra o estado offline e permite tentar de novo', (
    tester,
  ) async {
    var calls = 0;
    when(() => api.listProviderInbox(cursor: null)).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return ServiceRequestPage(items: [request('r1')], page: const PageMeta());
    });
    await pump(tester);

    expect(find.text('Sem ligação à internet'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
  });
}
