import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/features/search/presentation/categories_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';
import 'search_fixtures.dart';
import 'search_router_helper.dart';

void main() {
  testWidgets('lista categorias com subcategorias', (tester) async {
    final api = defaultApi();
    await pumpApp(
      tester,
      const CategoriesScreen(),
      overrides: apiOverrides(api),
    );
    await tester.pumpAndSettle();

    expect(find.text('Canalização'), findsOneWidget);
    expect(find.text('Eletricidade'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Fugas'), findsOneWidget);
  });

  testWidgets('tocar numa categoria abre a pesquisa já filtrada', (
    tester,
  ) async {
    final api = defaultApi();
    await pumpSearchRouter(tester, api, initialLocation: '/search/categories');

    await tester.tap(find.text('Eletricidade'));
    await tester.pumpAndSettle();

    verify(
      () => api.searchProviders(
        categoryId: 'cat-electric',
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).called(1);
  });

  testWidgets('erro offline com Tentar novamente; vazio com ação', (
    tester,
  ) async {
    final api = defaultApi();
    when(
      () => api.listCategories(parentId: any(named: 'parentId')),
    ).thenThrow(const OfflineException());
    await pumpApp(
      tester,
      const CategoriesScreen(),
      overrides: apiOverrides(api),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('errorRetryButton')), findsOneWidget);

    when(
      () => api.listCategories(parentId: any(named: 'parentId')),
    ).thenAnswer((_) async => const []);
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Sem categorias disponíveis'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}
