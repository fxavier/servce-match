import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/features/search/presentation/search_screen.dart';
import 'package:mobile/shared/widgets/skeleton_list.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/shared/widgets/picker_field.dart';

import '../../widget_helpers/pump_app.dart';
import 'search_fixtures.dart';
import 'search_router_helper.dart';

void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  Future<void> pumpScreen(
    WidgetTester tester,
    MockServiMatchApi api, {
    String? categoryId,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      SearchScreen(initialCategoryId: categoryId),
      overrides: apiOverrides(api),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('mostra os prestadores com nome, avaliação e selos', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpScreen(tester, api);

    expect(find.text('Mariana Cossa'), findsOneWidget);
    expect(find.text('Canalizadora há 12 anos'), findsOneWidget);
    expect(find.text('Verificado'), findsWidgets);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.text('(31)'), findsOneWidget);
    // Nunca ids crus no ecrã.
    expect(find.textContaining('p1'), findsNothing);
  });

  testWidgets('a categoria da rota vai ao servidor e aparece como filtro', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpScreen(tester, api, categoryId: 'cat-plumbing');

    verify(
      () => api.searchProviders(
        categoryId: 'cat-plumbing',
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).called(1);
    // O chip mostra o nome da categoria, não o id.
    expect(find.widgetWithText(InputChip, 'Canalização'), findsOneWidget);
    expect(find.textContaining('cat-plumbing'), findsNothing);
  });

  testWidgets('filtros: selo Verificado e ordem aplicam-se às cartas', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpScreen(tester, api);

    await tester.tap(find.byKey(const Key('searchFiltersButton')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('searchVerified')),
      200,
      scrollable:
          find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Scrollable),
              )
              .first,
    );
    await tester.tap(find.byKey(const Key('searchVerified')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('searchFiltersApply')));
    await tester.pumpAndSettle();

    expect(find.text('Mariana Cossa'), findsOneWidget);
    expect(find.text('Ana Machava'), findsOneWidget);
    expect(find.text('Joaquim Sitoe'), findsNothing);
    expect(find.text('Filtros (1)'), findsOneWidget);
    // Filtro do cliente: não houve novo pedido ao servidor.
    verify(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).called(1);
  });

  testWidgets('província → distrito (folhas, não dropdowns) filtra por zona', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpScreen(tester, api);

    await tester.tap(find.byKey(const Key('searchFiltersButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PickerField<Province>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cidade de Maputo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PickerField<District>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('KaMpfumo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchFiltersApply')));
    await tester.pumpAndSettle();

    verify(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: 'MOZ.011.001',
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).called(1);
    expect(find.widgetWithText(InputChip, 'KaMpfumo'), findsOneWidget);
  });

  testWidgets('pesquisa de texto envia q ao servidor', (tester) async {
    final api = defaultApi();
    await pumpScreen(tester, api);

    await tester.enterText(find.byKey(const Key('searchQueryField')), 'cano');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    verify(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: 'cano',
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).called(1);
  });

  testWidgets('scroll infinito: pede a página seguinte com o cursor', (
    tester,
  ) async {
    final api = defaultApi();
    when(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: null,
      ),
    ).thenAnswer((_) async => page([searchResults.first], next: 'c2'));
    when(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: 'c2',
      ),
    ).thenAnswer((_) async => page([searchResults[1]]));
    await pumpScreen(tester, api);

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(find.text('Joaquim Sitoe'), findsOneWidget);
  });

  testWidgets('vazio com filtros oferece limpar', (tester) async {
    final api = defaultApi();
    when(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer((_) async => page(const []));
    await pumpScreen(tester, api, categoryId: 'cat-plumbing');

    expect(find.text('Sem prestadores para estes filtros'), findsOneWidget);
    expect(find.text('Tente alargar os filtros escolhidos.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('searchEmptyClear')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Canalização'), findsNothing);
  });

  testWidgets('erro de rede mostra offline com Tentar novamente', (
    tester,
  ) async {
    final api = defaultApi();
    var calls = 0;
    when(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer((_) async {
      if (calls++ == 0) throw const OfflineException();
      return page(searchResults);
    });
    await pumpScreen(tester, api);

    expect(find.byKey(const Key('errorRetryButton')), findsOneWidget);
    expect(find.text('Mariana Cossa'), findsNothing);

    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Mariana Cossa'), findsOneWidget);
  });

  testWidgets('pesquisa por categoria → perfil → Pedir orçamento', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpSearchRouter(
      tester,
      api,
      initialLocation: '/search?categoryId=cat-electric',
    );

    await tester.tap(find.text('Mariana Cossa'));
    await tester.pumpAndSettle();
    expect(find.text('Sobre'), findsOneWidget);

    await tester.tap(find.byKey(const Key('searchRequestQuote')));
    await tester.pumpAndSettle();
    expect(
      find.text('NOVO /requests/new?categoryId=cat-electric'),
      findsOneWidget,
    );
  });

  group('filtros do cliente a esconder a primeira página', () {
    void stubPages(
      MockServiMatchApi api, {
      required Future<ProviderSummaryPage> Function() second,
    }) {
      ProviderSummaryPage first() =>
          page([searchResults[1]], next: 'c2'); // 3,9 estrelas
      when(
        () => api.searchProviders(
          categoryId: any(named: 'categoryId'),
          lat: any(named: 'lat'),
          lon: any(named: 'lon'),
          regionCode: any(named: 'regionCode'),
          q: any(named: 'q'),
          limit: any(named: 'limit'),
          cursor: null,
        ),
      ).thenAnswer((_) async => first());
      when(
        () => api.searchProviders(
          categoryId: any(named: 'categoryId'),
          lat: any(named: 'lat'),
          lon: any(named: 'lon'),
          regionCode: any(named: 'regionCode'),
          q: any(named: 'q'),
          limit: any(named: 'limit'),
          cursor: 'c2',
        ),
      ).thenAnswer((_) => second());
    }

    Future<void> applyVerified(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('searchFiltersButton')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.scrollUntilVisible(
        find.byKey(const Key('searchVerified')),
        200,
        scrollable:
            find
                .descendant(
                  of: find.byType(BottomSheet),
                  matching: find.byType(Scrollable),
                )
                .first,
      );
      await tester.tap(find.byKey(const Key('searchVerified')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('searchFiltersApply')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('página 2 tem resultados: não mostra "vazio"', (tester) async {
      final api = defaultApi();
      stubPages(api, second: () async => page([searchResults.first]));
      await pumpScreen(tester, api);
      await applyVerified(tester);
      await tester.pumpAndSettle();

      expect(find.text('Mariana Cossa'), findsOneWidget);
      expect(find.text('Sem prestadores para estes filtros'), findsNothing);
    });

    testWidgets('enquanto carrega a página 2 mostra esqueleto, não vazio', (
      tester,
    ) async {
      final api = defaultApi();
      final gate = Completer<ProviderSummaryPage>();
      stubPages(api, second: () => gate.future);
      await pumpScreen(tester, api, settle: false);
      await applyVerified(tester);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Sem prestadores para estes filtros'), findsNothing);
      expect(find.byType(SkeletonList), findsOneWidget);
      gate.complete(page([searchResults.first]));
      await tester.pumpAndSettle();
      expect(find.text('Mariana Cossa'), findsOneWidget);
    });

    testWidgets('página 2 offline: mostra erro com retry, não "vazio"', (
      tester,
    ) async {
      final api = defaultApi();
      var calls = 0;
      stubPages(
        api,
        second: () async {
          if (calls++ == 0) throw const OfflineException();
          return page([searchResults.first]);
        },
      );
      await pumpScreen(tester, api);
      await applyVerified(tester);
      await tester.pumpAndSettle();

      expect(find.text('Sem prestadores para estes filtros'), findsNothing);
      expect(find.byKey(const Key('errorRetryButton')), findsOneWidget);

      await tester.tap(find.byKey(const Key('errorRetryButton')));
      await tester.pumpAndSettle();
      expect(find.text('Mariana Cossa'), findsOneWidget);
    });

    testWidgets('sem mais páginas e tudo filtrado: aí sim "vazio"', (
      tester,
    ) async {
      final api = defaultApi();
      stubPages(api, second: () async => page([searchResults[1]]));
      await pumpScreen(tester, api);
      await applyVerified(tester);
      await tester.pumpAndSettle();

      expect(find.text('Sem prestadores para estes filtros'), findsOneWidget);
    });
  });
}
