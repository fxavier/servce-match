import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mocktail/mocktail.dart';

import 'search_fixtures.dart';
import 'search_router_helper.dart';

void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  // Ecrã alto: a lista é preguiçosa e as secções de baixo só se constroem
  // quando visíveis.
  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('mostra perfil, distribuição e avaliações com resposta', (
    tester,
  ) async {
    tall(tester);
    final semantics = tester.ensureSemantics();
    final api = defaultApi();
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    expect(find.text('Mariana Cossa'), findsOneWidget);
    expect(
      find.text('Reparações e instalações em Maputo e arredores.'),
      findsOneWidget,
    );
    expect(find.text('KaMpfumo, Maputo'), findsOneWidget);
    expect(find.text('Avaliações (31)'), findsOneWidget);
    expect(find.text('Mariana C.'), findsOneWidget);
    expect(find.text('Obrigada pela confiança!'), findsOneWidget);
    // Data em pt-PT/Maputo, não ISO.
    expect(find.text('NO SERVIMATCH DESDE 14/03/2025'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == '5 estrelas: 24',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('avaliações paginam por cursor', (tester) async {
    final api = defaultApi();
    when(
      () => api.listProviderReviews(
        'p1',
        limit: any(named: 'limit'),
        cursor: null,
      ),
    ).thenAnswer(
      (_) async => reviewsPage([review('r1', 'Mariana C.')], next: 'n'),
    );
    when(
      () => api.listProviderReviews(
        'p1',
        limit: any(named: 'limit'),
        cursor: 'n',
      ),
    ).thenAnswer((_) async => reviewsPage([review('r9', 'Rui M.')]));
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();

    expect(find.text('Rui M.'), findsOneWidget);
  });

  testWidgets('sem avaliações mostra o estado vazio', (tester) async {
    final api = defaultApi();
    when(
      () => api.getProvider('p1'),
    ).thenAnswer((_) async => profile(ratingCount: 0));
    when(
      () => api.listProviderReviews(
        any(),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer((_) async => reviewsPage(const []));
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      find.text('Este prestador ainda não tem avaliações.'),
      findsOneWidget,
    );
  });

  testWidgets('prestador inexistente (404) mostra "não encontrado", sem CTA', (
    tester,
  ) async {
    final api = defaultApi();
    when(() => api.getProvider('p1')).thenThrow(
      const ServerProblemException(
        ProblemDetails(title: 'Not Found', status: 404),
        statusCode: 404,
      ),
    );
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    expect(
      find.text('Não encontrámos o que procuras. Pode já não existir.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('searchRequestQuote')), findsNothing);
  });

  testWidgets('falha de rede mostra offline com retry, não um perfil vazio', (
    tester,
  ) async {
    final api = defaultApi();
    when(() => api.getProvider('p1')).thenThrow(const OfflineException());
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    expect(find.byKey(const Key('errorRetryButton')), findsOneWidget);
    expect(find.byKey(const Key('searchRequestQuote')), findsNothing);

    when(() => api.getProvider('p1')).thenAnswer((_) async => profile());
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchRequestQuote')), findsOneWidget);
  });

  testWidgets('duplo toque em Pedir orçamento abre o assistente uma vez', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpSearchRouter(
      tester,
      api,
      initialLocation: '/providers/p1?categoryId=cat-electric',
    );
    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.tap(
      find.byKey(const Key('searchRequestQuote')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(
      find.text('NOVO /requests/new?categoryId=cat-electric'),
      findsOneWidget,
    );
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchRequestQuote')), findsOneWidget);
  });

  testWidgets('categorias ainda a carregar: espera e usa a do perfil', (
    tester,
  ) async {
    final api = defaultApi();
    final gate = Completer<List<Category>>();
    when(
      () => api.listCategories(parentId: any(named: 'parentId')),
    ).thenAnswer((_) => gate.future);
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.pump();
    gate.complete(const [categoryPlumbing]);
    await tester.pumpAndSettle();

    expect(
      find.text('NOVO /requests/new?categoryId=cat-plumbing'),
      findsOneWidget,
    );
  });

  testWidgets('Pedir orçamento usa a categoria vinda da pesquisa', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpSearchRouter(
      tester,
      api,
      initialLocation: '/providers/p1?categoryId=cat-electric',
    );

    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.pumpAndSettle();

    expect(
      find.text('NOVO /requests/new?categoryId=cat-electric'),
      findsOneWidget,
    );
  });

  testWidgets('Pedir orçamento deduz a categoria pelo nome do perfil', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.pumpAndSettle();

    expect(
      find.text('NOVO /requests/new?categoryId=cat-plumbing'),
      findsOneWidget,
    );
  });

  testWidgets('com várias categorias pergunta qual', (tester) async {
    final api = defaultApi();
    when(() => api.getProvider('p1')).thenAnswer(
      (_) async =>
          profile(categoryNames: const ['Canalização', 'Eletricidade']),
    );
    await pumpSearchRouter(tester, api, initialLocation: '/providers/p1');

    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.pumpAndSettle();
    expect(find.text('Para que serviço?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Eletricidade'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('NOVO /requests/new?categoryId=cat-electric'),
      findsOneWidget,
    );
  });
}
