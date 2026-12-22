import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_work/presentation/request_detail_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'provider_work_test_kit.dart';

void main() {
  late MockServiMatchApi api;

  setUp(() => api = fakeApi());

  Future<void> pump(WidgetTester tester) =>
      pumpScreen(tester, const RequestDetailScreen(requestId: 'r1'), api);

  testWidgets('mostra a zona e nunca a morada exata', (tester) async {
    when(() => api.getRequest('r1')).thenAnswer((_) async => request('r1'));
    await pump(tester);

    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(
      find.text('A torneira não fecha e há água no chão.'),
      findsOneWidget,
    );
    expect(find.text('KaMpfumo, Maputo Cidade'), findsOneWidget);
    expect(find.textContaining('Rua Secreta'), findsNothing);
    expect(find.text('Enviar orçamento'), findsOneWidget);
  });

  testWidgets(
    'sem nomes de região resolvidos mostra a cidade, nunca o código',
    (tester) async {
      when(api.listRegions).thenThrow(const OfflineException());
      when(() => api.getRequest('r1')).thenAnswer((_) async => request('r1'));
      await pump(tester);

      expect(find.text('Maputo'), findsOneWidget);
      expect(find.textContaining('MOZ.'), findsNothing);
    },
  );

  testWidgets('"Enviar orçamento" abre o envio do pedido', (tester) async {
    when(() => api.getRequest('r1')).thenAnswer((_) async => request('r1'));
    await pump(tester);

    await tester.tap(find.byKey(const Key('sendProposalCta')));
    await tester.pumpAndSettle();

    expect(find.text('ecrã envio r1'), findsOneWidget);
  });

  testWidgets('pedido já fechado não oferece o envio, mostra o estado', (
    tester,
  ) async {
    when(
      () => api.getRequest('r1'),
    ).thenAnswer((_) async => request('r1', status: RequestStatus.completed));
    await pump(tester);

    expect(find.byKey(const Key('sendProposalCta')), findsNothing);
    expect(find.byKey(const Key('requestClosedNotice')), findsOneWidget);
    expect(find.text('Este pedido já não recebe propostas.'), findsOneWidget);
  });

  testWidgets('403 mostra o estado de gating com ação', (tester) async {
    when(() => api.getRequest('r1')).thenThrow(subscriptionRequired);
    await pump(tester);

    expect(
      find.text('Subscrição inativa ou perfil por aprovar'),
      findsOneWidget,
    );
    expect(find.text('Ver a subscrição'), findsOneWidget);
    // Sem pedido carregado não há CTA de envio.
    expect(find.text('Enviar orçamento'), findsNothing);
  });

  testWidgets('offline permite tentar de novo', (tester) async {
    var calls = 0;
    when(() => api.getRequest('r1')).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return request('r1');
    });
    await pump(tester);

    expect(find.text('Sem ligação à internet'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
  });
}
