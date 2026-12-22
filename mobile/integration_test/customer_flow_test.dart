import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/locale/market_locale.dart';

import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/test_fonts.dart';

/// Fluxo do cliente, ponta a ponta, com a app real contra o servidor falso:
/// procurar → perfil → pedir orçamento → publicar → conversa → mensagem →
/// aceitar proposta → concluir serviço → avaliar.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting(kMarketLocale);
    Intl.defaultLocale = kMarketLocale;
  });

  testWidgets('cliente: da pesquisa à avaliação', (tester) async {
    final backend = FakeBackend();
    await pumpServiMatch(tester, {UserRole.customer}, backend);
    final price = formatMoney(150000, 'MZN');

    // --- Início → "Procurar profissionais" -------------------------------
    expect(find.text(strings.homeCustomerGreeting('Ana')), findsOneWidget);
    await tapKey(tester, 'searchProvidersButton');
    expect(find.text(strings.search_title), findsOneWidget);
    expect(find.text('Carlos Mondlane'), findsOneWidget);
    expect(backend.where('GET', '/v1/search/providers'), hasLength(1));

    // --- Perfil do prestador → "Pedir orçamento" -------------------------
    await tapText(tester, 'Carlos Mondlane');
    expect(find.text(strings.search_providerTitle), findsOneWidget);
    expect(find.text('Canalizador com 10 anos de experiência'), findsWidgets);
    expect(
      backend.where('GET', '/v1/providers/${FakeBackend.providerId}'),
      isNotEmpty,
    );
    await tapKey(tester, 'searchRequestQuote');

    // --- Assistente: categoria vem do perfil (única correspondência) -----
    expect(find.text(strings.requestFormTitle), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('categoryField')),
        matching: find.text('Canalização'),
      ),
      findsOneWidget,
    );
    await tapKey(tester, 'wizardNextButton');
    await enter(tester, 'titleField', 'Fuga de água na cozinha');
    await enter(tester, 'descriptionField', 'A torneira não fecha.');
    await tapKey(tester, 'wizardNextButton');
    await pickOption(tester, 'provinceField', 'Cidade de Maputo');
    await pickOption(tester, 'districtField', 'KaMpfumo');
    await enter(tester, 'cityField', 'Maputo');
    await enter(tester, 'line1Field', 'Av. 24 de Julho');
    await tapKey(tester, 'wizardNextButton');
    // Rever
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(find.text('Canalização'), findsOneWidget);
    await tapKey(tester, 'submitRequestButton');

    // POST /v1/requests e depois publish, nesta ordem.
    final create = backend.only('POST', RegExp(r'^/v1/requests$'));
    expect(create.idempotencyKey, isNotEmpty);
    expect(create.json['categoryId'], FakeBackend.categoryId);
    expect(create.json['title'], 'Fuga de água na cozinha');
    expect(
      (create.json['address'] as Map)['regionCode'],
      FakeBackend.districtCode,
    );
    final publish = backend.only('POST', RegExp(r'/publish$'));
    expect(
      backend.requests.indexOf(publish),
      greaterThan(backend.requests.indexOf(create)),
    );

    // O assistente leva às propostas do pedido: o servidor já tem a do
    // prestador (efeito do matching).
    expect(find.text(strings.proposalsTitle), findsOneWidget);
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(find.text(strings.proposalsCountLabel(1)), findsOneWidget);
    expect(find.text('Carlos Mondlane'), findsOneWidget);
    expect(find.text(price), findsOneWidget);
    expect(find.text(strings.proposalStatusSent), findsOneWidget);

    // --- Conversa --------------------------------------------------------
    // Lacuna de contrato: a proposta não traz o `conversationId`. Chega-se à
    // conversa pelo separador "Conversas" (lista), como o cliente faria.
    await goBack(tester); // propostas → perfil
    await goBack(tester); // perfil → pesquisa
    await goBack(tester); // pesquisa → início
    await tapKey(tester, 'nav_chat_conversations');
    expect(find.text(strings.chat_listTitle), findsWidgets);
    expect(find.text('Carlos Mondlane'), findsOneWidget);
    await tapText(tester, 'Carlos Mondlane');
    expect(find.text('Bom dia, posso passar amanhã de manhã.'), findsOneWidget);

    await enter(tester, 'chat_composer', 'Fica combinado para amanhã.');
    await tapKey(tester, 'chat_send');
    final sent = backend.only('POST', '/messages');
    expect(
      sent.path,
      '/v1/conversations/${FakeBackend.conversationId}/messages',
    );
    expect(sent.json['body'], 'Fica combinado para amanhã.');
    expect(sent.idempotencyKey, isNotEmpty);
    expect(find.text('Fica combinado para amanhã.'), findsOneWidget);
    // Lacuna de contrato: o id do próprio só se aprende deste 201
    // (`chatKnownSenderIdProvider`); a mensagem enviada já aparece como sua.
    expect(find.text(strings.chat_statusFailed), findsNothing);

    // --- Aceitar a proposta ----------------------------------------------
    await goBack(tester); // conversa → separador Conversas
    await tapKey(tester, 'nav_customer_flow_requests');
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    await tapText(tester, 'Fuga de água na cozinha');
    expect(find.text(strings.proposalsTitle), findsOneWidget);

    final acceptButton = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('accept_'),
    );
    expect(acceptButton, findsOneWidget);
    await tester.ensureVisible(acceptButton);
    await tester.tap(acceptButton);
    await settle(tester);
    // ConfirmSheet com o resumo do que se aceita.
    expect(find.text(strings.customer_flow_accept_title), findsOneWidget);
    expect(find.text(price), findsWidgets);
    await tapKey(tester, 'confirmSheetConfirm');

    final accept = backend.only('POST', '/accept');
    expect(accept.idempotencyKey, isNotEmpty);
    expect(find.byKey(const Key('acceptSuccess')), findsOneWidget);
    expect(find.text(strings.customer_flow_accept_success), findsOneWidget);
    expect(find.text(strings.proposalStatusAccepted), findsOneWidget);
    expect(find.byKey(const Key('acceptError')), findsNothing);

    // --- Concluir o serviço ----------------------------------------------
    // Lacuna de contrato: nem o pedido nem a proposta trazem o `bookingId`.
    // Abre-se a marcação pelo caminho (deep link, ADR-0008) com o id que o
    // servidor criou ao aceitar.
    unawaitedPush(tester, bookingPath(FakeBackend.bookingId));
    await settle(tester);
    expect(find.text(strings.customer_flow_booking_title), findsOneWidget);
    expect(
      find.text(strings.customer_flow_booking_provider('Carlos Mondlane')),
      findsOneWidget,
    );
    expect(find.text(strings.bookingStatusConfirmed), findsOneWidget);
    expect(find.byKey(const Key('reviewBooking')), findsNothing);

    await tapKey(tester, 'completeBooking');
    expect(find.text(strings.customer_flow_complete_title), findsOneWidget);
    await tapKey(tester, 'confirmSheetConfirm');
    final complete = backend.only('POST', '/complete');
    expect(complete.path, '/v1/bookings/${FakeBackend.bookingId}/complete');
    expect(complete.idempotencyKey, isNotEmpty);
    expect(find.byKey(const Key('completeSuccess')), findsOneWidget);
    expect(find.text(strings.bookingStatusCompleted), findsOneWidget);

    // --- Avaliar ---------------------------------------------------------
    await tapKey(tester, 'reviewBooking');
    expect(find.text(strings.customer_flow_review_title), findsWidgets);
    expect(
      find.text(strings.customer_flow_review_heading('Carlos Mondlane')),
      findsOneWidget,
    );
    await tapKey(tester, 'star_5');
    await enter(tester, 'reviewComment', 'Serviço rápido e limpo.');
    await tapKey(tester, 'submitReview');

    final review = backend.only('POST', '/v1/reviews');
    expect(review.idempotencyKey, isNotEmpty);
    expect(review.json['bookingId'], FakeBackend.bookingId);
    // O alvo é o `users.id` da contraparte que a marcação devolveu.
    expect(review.json['targetId'], FakeBackend.providerUserId);
    expect(review.json['rating'], 5);
    expect(review.json['comment'], 'Serviço rápido e limpo.');
    expect(find.text(strings.customer_flow_review_done_title), findsOneWidget);

    await tapKey(tester, 'reviewDone');
    expect(find.text(strings.customer_flow_tab), findsWidgets);

    // Cada escrita não idempotente por natureza levou a sua chave.
    for (final w in [create, accept, complete, review, sent]) {
      expect(w.idempotencyKey, matches(RegExp(r'^[0-9a-f-]{36}$')));
    }
    expectHermetic(backend);
  });
}

/// Abre [path] por cima do ecrã atual (equivale a um *deep link*).
void unawaitedPush(WidgetTester tester, String path) {
  // ignore: discarded_futures
  routerOf(tester).push<void>(path);
}
