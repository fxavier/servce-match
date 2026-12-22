import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';

import '../widget_helpers/pump_router_app.dart';

void main() {
  const categories = [
    Category(id: 'cat-1', slug: 'canalizacao', name: 'Canalização', active: true),
    Category(id: 'cat-2', slug: 'eletricidade', name: 'Eletricidade', active: true),
  ];

  Future<void> open(WidgetTester tester, String location) async {
    await pumpRouterApp(
      tester,
      {UserRole.customer},
      overrides: [categoriesProvider.overrideWith((ref) async => categories)],
    );
    unawaited(GoRouter.of(tester.element(find.byType(NavigationBar))).push(location));
    await tester.pumpAndSettle();
    expect(find.byType(CreateRequestScreen), findsOneWidget);
  }

  Finder categoryText(String name) => find.descendant(
    of: find.byKey(const Key('categoryField')),
    matching: find.text(name),
  );

  testWidgets('newRequestPath(categoryId) pré-seleciona a categoria via router', (
    tester,
  ) async {
    await open(tester, newRequestPath(categoryId: 'cat-2'));
    expect(categoryText('Eletricidade'), findsOneWidget);
  });

  testWidgets('sem categoryId a categoria fica por escolher', (tester) async {
    await open(tester, newRequestPath());
    expect(categoryText('Canalização'), findsNothing);
    expect(categoryText('Eletricidade'), findsNothing);
  });

  testWidgets('categoryId desconhecido é ignorado', (tester) async {
    await open(tester, newRequestPath(categoryId: 'nao-existe'));
    expect(categoryText('Canalização'), findsNothing);
  });
}
