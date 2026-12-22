import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_work/presentation/my_proposals_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'provider_work_test_kit.dart';

const _uuid = '9f1c2d3e-0000-4000-8000-00000000abcd';

void main() {
  late MockServiMatchApi api;

  setUp(() => api = fakeApi());

  Future<void> pump(WidgetTester tester) =>
      pumpScreen(tester, const MyProposalsScreen(), api);

  testWidgets(
    'mostra o título do pedido, preço, estado e data — nunca o UUID',
    (tester) async {
      when(() => api.listMyProposals(cursor: null)).thenAnswer(
        (_) async => ProposalPage(
          items: [proposal('p1', requestId: _uuid)],
          page: const PageMeta(),
        ),
      );
      when(() => api.getRequest(_uuid)).thenAnswer(
        (_) async => request(_uuid, title: 'Fuga de água na cozinha'),
      );
      await pump(tester);

      expect(find.text('Fuga de água na cozinha'), findsOneWidget);
      expect(find.text(formatMoney(120050, 'MZN')), findsOneWidget);
      expect(find.text('Enviada'), findsOneWidget);
      expect(find.textContaining('02/03/2026'), findsOneWidget);
      expect(find.textContaining(_uuid), findsNothing);
      expect(find.textContaining('9f1c'), findsNothing);
    },
  );

  testWidgets(
    'sem título (pedido não legível) mostra rótulo neutro, não o UUID',
    (tester) async {
      when(() => api.listMyProposals(cursor: null)).thenAnswer(
        (_) async => ProposalPage(
          items: [proposal('p1', requestId: _uuid)],
          page: const PageMeta(),
        ),
      );
      when(() => api.getRequest(_uuid)).thenThrow(const OfflineException());
      await pump(tester);

      expect(find.text('Pedido sem título'), findsOneWidget);
      expect(find.textContaining(_uuid), findsNothing);
    },
  );

  testWidgets('enquanto o título carrega não pisca o rótulo de erro', (
    tester,
  ) async {
    final gate = Completer<ServiceRequest>();
    when(() => api.listMyProposals(cursor: null)).thenAnswer(
      (_) async => ProposalPage(
        items: [proposal('p1', requestId: _uuid)],
        page: const PageMeta(),
      ),
    );
    when(() => api.getRequest(_uuid)).thenAnswer((_) => gate.future);
    await pumpScreen(tester, const MyProposalsScreen(), api);

    expect(find.text('Pedido sem título'), findsNothing);
    gate.complete(request(_uuid, title: 'Fuga de água na cozinha'));
    await tester.pumpAndSettle();
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
  });

  testWidgets('pagina por cursor', (tester) async {
    when(() => api.listMyProposals(cursor: null)).thenAnswer(
      (_) async => ProposalPage(
        items: [proposal('p1', requestId: 'a', cents: 10000)],
        page: const PageMeta(nextCursor: 'c2'),
      ),
    );
    when(() => api.listMyProposals(cursor: 'c2')).thenAnswer(
      (_) async => ProposalPage(
        items: [proposal('p2', requestId: 'b', cents: 20000)],
        page: const PageMeta(),
      ),
    );
    when(() => api.getRequest(any())).thenAnswer(
      (i) async => request(
        i.positionalArguments.first as String,
        title: 'Pedido ${i.positionalArguments.first}',
      ),
    );
    await pump(tester);

    expect(find.text('Pedido a'), findsOneWidget);
    expect(find.text('Pedido b'), findsOneWidget);
  });

  testWidgets('vazio explica o que acontece depois de enviar', (tester) async {
    when(
      () => api.listMyProposals(cursor: null),
    ).thenAnswer((_) async => const ProposalPage(items: [], page: PageMeta()));
    await pump(tester);

    expect(find.text('Ainda sem propostas enviadas'), findsOneWidget);
  });

  testWidgets('403 mostra o estado de gating', (tester) async {
    when(() => api.listMyProposals(cursor: null)).thenThrow(notApproved);
    await pump(tester);

    expect(
      find.text('Subscrição inativa ou perfil por aprovar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ver o meu perfil'));
    await tester.pumpAndSettle();
    expect(find.text('ecrã perfil'), findsOneWidget);
  });

  testWidgets('offline mostra o estado offline', (tester) async {
    when(
      () => api.listMyProposals(cursor: null),
    ).thenThrow(const OfflineException());
    await pump(tester);

    expect(find.text('Sem ligação à internet'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}
