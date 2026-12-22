import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/app/router.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/authentication/presentation/login_screen.dart';
import 'package:mobile/features/authentication/presentation/register_screen.dart';
import 'package:mobile/features/home/presentation/guest_home.dart';
import 'package:mobile/features/info/presentation/faq_screen.dart';
import 'package:mobile/features/proposals/presentation/proposals_screen.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';
import 'package:mobile/features/search/presentation/search_screen.dart';

import '../widget_helpers/pump_router_app.dart';

const _category = Category(
  id: 'cat-1',
  slug: 'canalizacao',
  name: 'Canalização',
  active: true,
);

/// A navegação de um visitante: explorar sem conta, login só ao publicar.
void main() {
  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  GoRouter routerOf(WidgetTester tester) =>
      containerOf(tester).read(goRouterProvider);

  Future<void> submitLogin(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('loginEmail')), 'a@b.mz');
    await tester.enterText(find.byKey(const Key('loginPassword')), 'segredo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
  }

  testWidgets('arranca no Início, sem login nem pedidos autenticados', (
    tester,
  ) async {
    final network = HermeticNetwork();
    await pumpRouterApp(tester, null, network: network);

    expect(find.byType(GuestHome), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Separadores privados: convite, e nada pedido ao servidor por eles.
    for (final key in ['nav_customer_flow_requests', 'nav_chat_conversations']) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('signInPromptButton')), findsOneWidget);
    }
    expect(
      network.requests.map((r) => r.path).toSet(),
      everyElement(
        isIn([
          '/v1/categories',
          '/v1/search/providers',
          '/v1/subscription-plans',
        ]),
      ),
    );

    await tester.tap(find.byKey(const Key('navAccount')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('signInPromptButton')), findsOneWidget);
    expect(find.byKey(const Key('logoutButton')), findsNothing);
  });

  testWidgets('pesquisa e páginas informativas abrem sem sessão', (
    tester,
  ) async {
    await pumpRouterApp(tester, null);
    routerOf(tester).go(searchRoutePath);
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    routerOf(tester).go(faqPath);
    await tester.pumpAndSettle();
    expect(find.byType(FaqScreen), findsOneWidget);
  });

  testWidgets('rota privada pede login e, depois de entrar, segue para lá', (
    tester,
  ) async {
    await pumpRouterApp(tester, null);
    routerOf(tester).go(proposalsRoutePath('r1'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ProposalsScreen), findsNothing);

    await submitLogin(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(ProposalsScreen), findsOneWidget);
  });

  Future<void> openReviewStep(WidgetTester tester) async {
    unawaited(routerOf(tester).push(newRequestPath()));
    await tester.pumpAndSettle();
    containerOf(tester)
        .read(createRequestDraftProvider.notifier)
        .update(
          (d) => d.copyWith(
            step: 3,
            category: _category,
            title: 'Fuga de água',
            province: const Province(code: 'P', name: 'Maputo', districts: []),
            district: const District(code: 'D', name: 'KaMpfumo'),
            city: 'Maputo',
          ),
        );
    await tester.pumpAndSettle();
  }

  testWidgets('publicar pede login e volta ao pedido com o rascunho', (
    tester,
  ) async {
    final network = HermeticNetwork();
    await pumpRouterApp(
      tester,
      null,
      network: network,
      overrides: [
        categoriesProvider.overrideWith((ref) async => const [_category]),
      ],
    );
    await openReviewStep(tester);
    await tester.tap(find.byKey(const Key('submitRequestButton')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    // Sem sessão nada é enviado.
    expect(network.requests.where((r) => r.method == 'POST'), isEmpty);

    await submitLogin(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(CreateRequestScreen), findsOneWidget);
    expect(find.text('Fuga de água'), findsOneWidget);

    // Já com sessão, o mesmo botão publica.
    await tester.tap(find.byKey(const Key('submitRequestButton')));
    await tester.pumpAndSettle();
    expect(network.requests.where((r) => r.method == 'POST'), hasLength(1));
  });

  Future<void> fillAndRegister(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('registerName')), 'Ana');
    await tester.enterText(find.byKey(const Key('registerEmail')), 'a@b.mz');
    await tester.enterText(
      find.byKey(const Key('registerPassword')),
      r'Sup3r$ecreto!',
    );
    await tester.ensureVisible(find.byKey(const Key('registerSubmit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerSubmit')));
    await tester.pumpAndSettle();
  }

  testWidgets('publicar → criar conta → volta ao pedido, já com sessão', (
    tester,
  ) async {
    await pumpRouterApp(tester, null);
    await openReviewStep(tester);
    await tester.tap(find.byKey(const Key('submitRequestButton')));
    await tester.pumpAndSettle();
    await fillAndRegister(tester);

    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(CreateRequestScreen), findsOneWidget);
    expect(find.text('Fuga de água'), findsOneWidget);
  });

  testWidgets('criar conta de prestador abre o Painel', (tester) async {
    await pumpRouterApp(tester, null);
    await tester.tap(find.byKey(const Key('guestLoginButton')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerRole_provider')));
    await tester.tap(find.byKey(const Key('registerBack')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerRole_provider')));
    await tester.enterText(find.byKey(const Key('registerName')), 'Rui');
    await tester.enterText(find.byKey(const Key('registerEmail')), 'r@b.mz');
    await tester.enterText(
      find.byKey(const Key('registerPassword')),
      r'Sup3r$ecreto!',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Painel'), findsOneWidget);
  });

  testWidgets('fechar o login sem entrar mantém o pedido', (tester) async {
    await pumpRouterApp(tester, null);
    await openReviewStep(tester);
    await tester.tap(find.byKey(const Key('submitRequestButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('loginClose')));
    await tester.pumpAndSettle();
    expect(find.text('Fuga de água'), findsOneWidget);
  });

  testWidgets('entrar como prestador troca os separadores', (tester) async {
    await pumpRouterApp(tester, null, loginRoles: {UserRole.provider});
    await tester.tap(find.byKey(const Key('guestLoginButton')));
    await tester.pumpAndSettle();
    await submitLogin(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Painel'), findsOneWidget);
  });

  testWidgets('renovar o token não tira o utilizador do ecrã aberto', (
    tester,
  ) async {
    await pumpRouterApp(tester, {UserRole.customer});
    unawaited(routerOf(tester).push(searchRoutePath));
    await tester.pumpAndSettle();
    await containerOf(tester)
        .read(authControllerProvider.notifier)
        .forceRefresh();
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
  });
}
