import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/proposals/presentation/proposals_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

Proposal _proposal(
  String id,
  String name, {
  int cents = 120000,
  int? days,
  double rating = 4,
  ProposalStatus status = ProposalStatus.sent,
}) => Proposal(
  id: id,
  requestId: 'req-1',
  providerId: 'prov-$id',
  providerSummary: ProviderSummary(
    id: 'prov-$id',
    displayName: name,
    ratingAvg: rating,
    ratingCount: 3,
  ),
  price: Money(amountCents: cents, currency: 'MZN'),
  leadTimeDays: days,
  status: status,
  createdAt: DateTime.utc(2026, 1, 2),
);

ServiceRequest _request(RequestStatus status) => ServiceRequest(
  id: 'req-1',
  customerId: 'c1',
  title: 'Fuga de água',
  status: status,
  proposalCount: 2,
  createdAt: DateTime.utc(2026, 1, 1),
);

void main() {
  late _MockServiMatchApi api;

  setUp(() {
    api = _MockServiMatchApi();
    when(
      () => api.getRequest('req-1'),
    ).thenAnswer((_) async => _request(RequestStatus.inNegotiation));
  });

  void stubProposals(List<Proposal> items) {
    when(() => api.listRequestProposals('req-1', cursor: null)).thenAnswer(
      (_) async => ProposalPage(items: items, page: const PageMeta()),
    );
  }

  Future<void> pump(WidgetTester tester) async {
    await pumpApp(
      tester,
      const ProposalsScreen(requestId: 'req-1'),
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAccept(WidgetTester tester, String id) async {
    final button = find.byKey(Key('accept_$id'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('ordena por preço, prazo e avaliação', (tester) async {
    // Ecrã alto: a lista é preguiçosa e todos os cartões têm de estar à vista.
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    stubProposals([
      _proposal('a', 'Alfa', cents: 300000, days: 5, rating: 5),
      _proposal('b', 'Beta', cents: 100000, days: 9, rating: 3),
      _proposal('c', 'Gama', cents: 200000, days: 1, rating: 4),
    ]);
    await pump(tester);

    // Preço (omissão): Beta < Gama < Alfa.
    expect(top(tester, 'Beta'), lessThan(top(tester, 'Gama')));
    expect(top(tester, 'Gama'), lessThan(top(tester, 'Alfa')));

    await tester.tap(find.byKey(const Key('sort_leadTime')));
    await tester.pumpAndSettle();
    expect(top(tester, 'Gama'), lessThan(top(tester, 'Alfa')));
    expect(top(tester, 'Alfa'), lessThan(top(tester, 'Beta')));

    await tester.tap(find.byKey(const Key('sort_rating')));
    await tester.pumpAndSettle();
    expect(top(tester, 'Alfa'), lessThan(top(tester, 'Gama')));
    expect(top(tester, 'Gama'), lessThan(top(tester, 'Beta')));
  });

  testWidgets('só propostas por responder têm "Aceitar"', (tester) async {
    stubProposals([
      _proposal('a', 'Alfa'),
      _proposal('b', 'Beta', status: ProposalStatus.superseded),
    ]);
    await pump(tester);

    expect(find.byKey(const Key('accept_a')), findsOneWidget);
    expect(find.byKey(const Key('accept_b')), findsNothing);
    // "Conversar" não tem id de conversa no contrato: não se oferece.
    expect(find.text('Conversar'), findsNothing);
  });

  testWidgets('aceitar: folha de confirmação, uma chamada e estado de sucesso', (
    tester,
  ) async {
    stubProposals([_proposal('a', 'Alfa', days: 2)]);
    when(
      () => api.acceptProposal('a', idempotencyKey: any(named: 'idempotencyKey')),
    ).thenAnswer(
      (_) async => _proposal('a', 'Alfa', status: ProposalStatus.accepted),
    );
    await pump(tester);

    await tapAccept(tester, 'a');
    // Resumo: prestador, preço e prazo.
    expect(find.text('Aceitar esta proposta?'), findsOneWidget);
    expect(find.text('Prazo: 2 dias'), findsWidgets);
    verifyNever(
      () => api.acceptProposal(any(), idempotencyKey: any(named: 'idempotencyKey')),
    );

    stubProposals([_proposal('a', 'Alfa', status: ProposalStatus.accepted)]);
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();

    verify(
      () => api.acceptProposal('a', idempotencyKey: any(named: 'idempotencyKey')),
    ).called(1);
    expect(find.byKey(const Key('acceptSuccess')), findsOneWidget);
    expect(find.byKey(const Key('accept_a')), findsNothing);
    expect(find.text('Aceite'), findsOneWidget);
  });

  testWidgets('cancelar a confirmação não chama o servidor', (tester) async {
    stubProposals([_proposal('a', 'Alfa')]);
    await pump(tester);

    await tapAccept(tester, 'a');
    await tester.tap(find.byKey(const Key('confirmSheetCancel')));
    await tester.pumpAndSettle();

    verifyNever(
      () => api.acceptProposal(any(), idempotencyKey: any(named: 'idempotencyKey')),
    );
  });

  testWidgets('falha de rede: o retry reutiliza a Idempotency-Key', (
    tester,
  ) async {
    stubProposals([_proposal('a', 'Alfa')]);
    final keys = <String>[];
    var calls = 0;
    when(
      () => api.acceptProposal('a', idempotencyKey: any(named: 'idempotencyKey')),
    ).thenAnswer((invocation) async {
      keys.add(invocation.namedArguments[#idempotencyKey] as String);
      if (++calls == 1) throw const OfflineException();
      return _proposal('a', 'Alfa', status: ProposalStatus.accepted);
    });
    await pump(tester);

    await tapAccept(tester, 'a');
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('acceptError')), findsOneWidget);
    expect(find.text('Verifica a tua ligação e tenta novamente.'), findsWidgets);

    await tapAccept(tester, 'a');
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();

    expect(keys, hasLength(2));
    expect(keys[1], keys[0]);
    expect(find.byKey(const Key('acceptSuccess')), findsOneWidget);
  });

  testWidgets('409 mostra a explicação do servidor e a chave é descartada', (
    tester,
  ) async {
    stubProposals([_proposal('a', 'Alfa')]);
    final keys = <String>[];
    when(
      () => api.acceptProposal('a', idempotencyKey: any(named: 'idempotencyKey')),
    ).thenAnswer((invocation) async {
      keys.add(invocation.namedArguments[#idempotencyKey] as String);
      throw const ServerProblemException(
        ProblemDetails(
          title: 'Conflito',
          status: 409,
          detail: 'A proposta já expirou.',
        ),
        statusCode: 409,
      );
    });
    await pump(tester);

    await tapAccept(tester, 'a');
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('A proposta já expirou.'), findsOneWidget);

    await tapAccept(tester, 'a');
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();
    // Resposta definitiva: o novo gesto é outra intenção.
    expect(keys, hasLength(2));
    expect(keys[1], isNot(keys[0]));
  });
}
