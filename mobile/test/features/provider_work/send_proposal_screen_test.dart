import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_work/presentation/send_proposal_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'provider_work_test_kit.dart';

void main() {
  late MockServiMatchApi api;

  setUpAll(() => registerFallbackValue(FakeCreateProposal()));

  setUp(() {
    api = fakeApi();
    when(() => api.getRequest('r1')).thenAnswer((_) async => request('r1'));
    when(api.getMyProviderProfile).thenThrow(const OfflineException());
  });

  Future<void> pump(WidgetTester tester) =>
      pumpScreen(tester, const SendProposalScreen(requestId: 'r1'), api);

  Future<void> fill(
    WidgetTester tester, {
    String price = '1 200,50',
    String description = 'Troca da torneira e vedação.',
    String leadTime = '2',
  }) async {
    await tester.enterText(find.byKey(const Key('proposalPrice')), price);
    await tester.enterText(
      find.byKey(const Key('proposalDescription')),
      description,
    );
    await tester.enterText(find.byKey(const Key('proposalLeadTime')), leadTime);
  }

  Future<void> preview(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('previewProposal')));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('sendProposal')));
    await tester.pumpAndSettle();
  }

  testWidgets('pré-visualiza como o cliente vê e só então envia em cêntimos', (
    tester,
  ) async {
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => proposal('p1', requestId: 'r1'));
    await pump(tester);

    await fill(tester);
    await preview(tester);

    // Pré-visualização: ainda nada foi enviado.
    expect(find.text('Assim vê o cliente'), findsOneWidget);
    expect(find.text(formatMoney(120050, 'MZN')), findsOneWidget);
    expect(find.text('Troca da torneira e vedação.'), findsOneWidget);
    expect(find.text('O teu perfil'), findsOneWidget);
    verifyNever(
      () => api.createProposal(
        any(),
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );

    await send(tester);

    final captured =
        verify(
          () => api.createProposal(
            'r1',
            captureAny(),
            idempotencyKey: captureAny(named: 'idempotencyKey'),
          ),
        ).captured;
    final body = captured[0] as CreateProposal;
    expect(body.price, const Money(amountCents: 120050, currency: 'MZN'));
    expect(body.description, 'Troca da torneira e vedação.');
    expect(body.leadTimeDays, 2);
    expect(body.validUntil, isNull);
    expect(captured[1] as String, isNotEmpty);
    // Sucesso leva às minhas propostas.
    expect(find.text('ecrã as minhas propostas'), findsOneWidget);
  });

  testWidgets('aceita o preço com ponto decimal', (tester) async {
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => proposal('p1', requestId: 'r1'));
    await pump(tester);

    await fill(tester, price: '1200.5');
    await preview(tester);
    expect(find.text(formatMoney(120050, 'MZN')), findsOneWidget);
  });

  testWidgets(
    'preço inválido e descrição vazia não passam à pré-visualização',
    (tester) async {
      await pump(tester);

      await fill(tester, price: '1.500,00', description: '  ');
      await preview(tester);

      expect(
        find.text('Introduz um preço válido, por exemplo 1500,00.'),
        findsOneWidget,
      );
      expect(
        find.text('Descreve o que está incluído no orçamento.'),
        findsOneWidget,
      );
      expect(find.text('Assim vê o cliente'), findsNothing);
    },
  );

  testWidgets('o retry reutiliza a Idempotency-Key; conteúdo novo gera outra', (
    tester,
  ) async {
    final results = <Object>[
      const OfflineException(),
      const OfflineException(),
    ];
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {
      if (results.isNotEmpty) throw results.removeAt(0);
      return proposal('p1', requestId: 'r1');
    });
    await pump(tester);

    await fill(tester);
    await preview(tester);
    await send(tester); // falha offline
    expect(
      find.text('Verifica a tua ligação e tenta novamente.'),
      findsWidgets,
    );
    await send(tester); // retry, mesmo conteúdo

    // Edita o preço: é outra intenção.
    await tester.tap(find.byKey(const Key('editProposal')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('proposalPrice')), '1300');
    await preview(tester);
    await send(tester);

    final keys =
        verify(
          () => api.createProposal(
            'r1',
            any(),
            idempotencyKey: captureAny(named: 'idempotencyKey'),
          ),
        ).captured.cast<String>();
    expect(keys, hasLength(3));
    expect(keys[1], keys[0], reason: 'retry com o mesmo conteúdo');
    expect(keys[2], isNot(keys[0]), reason: 'conteúdo alterado');
  });

  testWidgets('5xx mantém a Idempotency-Key; 422 definitivo descarta-a', (
    tester,
  ) async {
    final results = <Object>[serverProblem(503), serverProblem(422)];
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {
      if (results.isNotEmpty) throw results.removeAt(0);
      return proposal('p1', requestId: 'r1');
    });
    await pump(tester);

    await fill(tester);
    await preview(tester);
    await send(tester); // 503
    await send(tester); // mesma chave -> 422 definitivo
    await send(tester); // chave nova

    final keys =
        verify(
          () => api.createProposal(
            'r1',
            any(),
            idempotencyKey: captureAny(named: 'idempotencyKey'),
          ),
        ).captured.cast<String>();
    expect(keys, hasLength(3));
    expect(keys[1], keys[0], reason: 'após 5xx a chave mantém-se');
    expect(keys[2], isNot(keys[1]), reason: 'após 4xx a chave renova-se');
  });

  testWidgets('403 ao enviar mostra o estado de gating com ação', (
    tester,
  ) async {
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(subscriptionRequired);
    await pump(tester);

    await fill(tester);
    await preview(tester);
    await send(tester);

    expect(
      find.text('Subscrição inativa ou perfil por aprovar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ver a subscrição'));
    await tester.pumpAndSettle();
    expect(find.text('ecrã subscrição'), findsOneWidget);
  });

  testWidgets('422 mostra o motivo do servidor e permite corrigir', (
    tester,
  ) async {
    when(
      () => api.createProposal(
        'r1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(serverProblem(422, detail: 'Já enviaste uma proposta.'));
    await pump(tester);

    await fill(tester);
    await preview(tester);
    await send(tester);

    expect(find.text('Já enviaste uma proposta.'), findsOneWidget);
    expect(find.byKey(const Key('editProposal')), findsOneWidget);
  });
}
