import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/proposals/presentation/proposals_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

Proposal _proposal(String id, String name, {int cents = 120000}) => Proposal(
  id: id,
  requestId: 'req-1',
  providerId: 'prov-$id',
  providerSummary: ProviderSummary(
    id: 'prov-$id',
    displayName: name,
    ratingAvg: 4.5,
    ratingCount: 12,
    verified: true,
  ),
  price: Money(amountCents: cents, currency: 'MZN'),
  leadTimeDays: 1,
  status: ProposalStatus.sent,
  createdAt: DateTime.utc(2026, 1, 2),
);

void main() {
  late _MockServiMatchApi api;

  setUp(() {
    api = _MockServiMatchApi();
    when(() => api.getRequest('req-1')).thenAnswer(
      (_) async => ServiceRequest(
        id: 'req-1',
        customerId: 'c1',
        title: 'Fuga de água',
        category: const Category(
          id: 'cat',
          slug: 'c',
          name: 'Canalização',
          active: true,
        ),
        address: const Address(line1: 'Av. Julius Nyerere', city: 'Maputo'),
        status: RequestStatus.inNegotiation,
        proposalCount: 2,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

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

  testWidgets('mostra o pedido e pagina as propostas por cursor', (
    tester,
  ) async {
    when(() => api.listRequestProposals('req-1', cursor: null)).thenAnswer(
      (_) async => ProposalPage(
        items: [_proposal('p1', 'Canalizações Matola')],
        page: const PageMeta(nextCursor: 'c2'),
      ),
    );
    when(() => api.listRequestProposals('req-1', cursor: 'c2')).thenAnswer(
      (_) async => ProposalPage(
        items: [_proposal('p2', 'João Sitoe', cents: 95000)],
        page: const PageMeta(),
      ),
    );

    await pump(tester);

    expect(find.text('Fuga de água'), findsOneWidget);
    expect(find.text('Categoria: Canalização'), findsOneWidget);
    expect(find.text('Morada: Av. Julius Nyerere, Maputo'), findsOneWidget);
    expect(find.text('2 propostas'), findsOneWidget);
    // Ordenadas por preço (omissão): a 2.ª página, mais barata, vem primeiro.
    await tester.scrollUntilVisible(find.text('Canalizações Matola'), 200);
    expect(find.text('Canalizações Matola'), findsOneWidget);
    expect(find.text(formatMoney(120000, 'MZN')), findsOneWidget);
    expect(find.text('Prazo: 1 dia'), findsWidgets);
    expect(find.text('Enviada'), findsWidgets);
    // Nunca o valor cru do enum.
    expect(find.text('SENT'), findsNothing);

    // O rodapé visível pediu a 2.ª página, que se junta à 1.ª.
    await tester.scrollUntilVisible(find.text('João Sitoe'), -200);
    expect(find.text(formatMoney(95000, 'MZN')), findsOneWidget);
    verify(() => api.listRequestProposals('req-1', cursor: 'c2')).called(1);
  });

  testWidgets('sem propostas mostra o estado vazio', (tester) async {
    when(
      () => api.listRequestProposals('req-1', cursor: null),
    ).thenAnswer((_) async => const ProposalPage(items: [], page: PageMeta()));

    await pump(tester);

    expect(find.text('Ainda sem propostas'), findsOneWidget);
  });

  testWidgets('erro de rede mostra o estado offline e volta a tentar', (
    tester,
  ) async {
    when(
      () => api.listRequestProposals('req-1', cursor: null),
    ).thenThrow(const OfflineException());

    await pump(tester);
    expect(find.text('Sem ligação à internet'), findsOneWidget);

    when(() => api.listRequestProposals('req-1', cursor: null)).thenAnswer(
      (_) async => ProposalPage(
        items: [_proposal('p1', 'Canalizações Matola')],
        page: const PageMeta(),
      ),
    );
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();

    expect(find.text('Canalizações Matola'), findsOneWidget);
  });
}
