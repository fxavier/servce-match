import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/shared/widgets/app_button.dart';

import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/test_fonts.dart';

/// Fluxo do prestador, ponta a ponta, com a app real contra o servidor falso:
/// perfil → subscrição (planos, pagador, push, confirmação) → pedidos
/// elegíveis → enviar proposta → ver em "Propostas".
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting(kMarketLocale);
    Intl.defaultLocale = kMarketLocale;
  });

  testWidgets('prestador: do perfil à proposta enviada', (tester) async {
    final backend = FakeBackend();
    await pumpServiMatch(tester, {UserRole.provider}, backend);
    final planPrice = formatMoney(150000, 'MZN');

    // --- Painel do prestador: ainda sem subscrição -----------------------
    expect(find.text(strings.homeCustomerGreeting('Ana')), findsOneWidget);
    expect(find.text(strings.subscriptionNoneTitle), findsOneWidget);

    // --- Conta → "O meu perfil": editar a frase de destaque --------------
    await tapKey(tester, 'navAccount');
    await tapKey(tester, 'accountProviderProfileTile');
    expect(find.text(strings.provider_profile_title), findsWidgets);
    expect(find.text('Eletricista certificada'), findsOneWidget);
    // Sem alterações não há nada a guardar.
    expect(
      tester
          .widget<AppButton>(find.byKey(const Key('profileSaveButton')))
          .onPressed,
      isNull,
    );

    await enter(
      tester,
      'profileHeadlineField',
      'Eletricista certificada e pontual',
    );
    await tapKey(tester, 'profileSaveButton');

    final put = backend.only('PUT', '/v1/providers/me');
    expect(put.idempotencyKey, isNotEmpty);
    expect(put.json['headline'], 'Eletricista certificada e pontual');
    expect(put.json['categoryIds'], [FakeBackend.categoryId]);
    expect(put.json['regionCodes'], [FakeBackend.districtCode]);
    expect(put.json['portfolioImageIds'], isEmpty);
    expect(find.byKey(const Key('profileSaved')), findsOneWidget);
    expect(find.text(strings.provider_profile_saved), findsOneWidget);
    expect(find.byKey(const Key('profileSaveError')), findsNothing);
    await goBack(tester);

    // --- Conta → Subscrição → Planos -------------------------------------
    await tapKey(tester, 'accountSubscriptionTile');
    expect(find.text(strings.subscriptionNoneTitle), findsOneWidget);
    await tapKey(tester, 'subscriptionPlansButton');
    expect(find.text(strings.subscription_plans_title), findsOneWidget);
    expect(find.text('Profissional'), findsOneWidget);
    expect(find.text(planPrice), findsOneWidget);

    // Escolher o plano abre a folha do pagador; o número é claramente falso.
    await tapKey(tester, 'choosePlan_PRO');
    expect(
      find.text(strings.subscription_subscribe_title('Profissional')),
      findsOneWidget,
    );
    await enter(tester, 'payerMsisdnField', FakeBackend.fakeMsisdnInput);
    await tapKey(tester, 'payerSaveButton', settleAfter: false);
    await pumpFrames(tester, 10);

    final subscribe = backend.only('POST', RegExp(r'^/v1/subscriptions$'));
    expect(subscribe.idempotencyKey, isNotEmpty);
    expect(subscribe.json, {
      'payerMsisdn': FakeBackend.fakeMsisdn,
      'wallet': 'MPESA',
      'planId': FakeBackend.planId,
    });

    // Push USSD enviado: a app volta à subscrição e fica à espera (barra de
    // progresso animada: sem `pumpAndSettle`).
    expect(find.byKey(const Key('checkoutWaiting')), findsOneWidget);
    expect(find.text(strings.checkoutWaitingTitle), findsOneWidget);
    expect(find.text(strings.subscriptionStatusPending), findsOneWidget);
    expect(find.byKey(const Key('subscriptionPayer')), findsOneWidget);
    expect(find.textContaining(FakeBackend.maskedMsisdn), findsWidgets);
    // O número completo nunca é mostrado depois de enviado.
    expect(find.textContaining(FakeBackend.fakeMsisdn), findsNothing);

    // O gateway confirma o pagamento; o próximo *poll* (5 s) vê `ACTIVE`.
    final pollsBefore = backend.where('GET', '/v1/subscriptions/me').length;
    backend.confirmPayment();
    await tester.pump(const Duration(seconds: 6));
    await pumpFrames(tester, 5);
    expect(
      backend.where('GET', '/v1/subscriptions/me').length,
      greaterThan(pollsBefore),
    );
    expect(find.byKey(const Key('checkoutPaid')), findsOneWidget);
    expect(find.text(strings.checkoutPaidMessage), findsOneWidget);
    expect(find.text(strings.subscriptionStatusActive), findsOneWidget);
    expect(find.byKey(const Key('checkoutWaiting')), findsNothing);
    await settle(tester);
    await goBack(tester); // subscrição → Conta

    // --- Separador "Pedidos": o servidor já concede visibilidade ---------
    await tapKey(tester, 'nav_provider_work_inbox');
    expect(find.text(strings.provider_work_inbox_title), findsOneWidget);
    expect(find.byKey(const Key('gateSubscriptionAction')), findsNothing);
    expect(find.text('Reparar torneira da cozinha'), findsOneWidget);
    await tapText(tester, 'Reparar torneira da cozinha');

    expect(find.text(strings.provider_work_detail_title), findsOneWidget);
    await tapKey(tester, 'sendProposalCta');

    // --- Enviar proposta: formulário → pré-visualização → envio ----------
    expect(find.text(strings.provider_work_send_title), findsWidgets);
    await enter(tester, 'proposalPrice', '1500,00');
    await enter(tester, 'proposalDescription', 'Troca do sifão e vedação.');
    await enter(tester, 'proposalLeadTime', '3');
    await tapKey(tester, 'previewProposal');
    expect(find.text(strings.provider_work_send_preview_title), findsOneWidget);
    expect(find.text(planPrice), findsOneWidget); // 1500,00 MTn
    expect(find.text('Ana Machava'), findsOneWidget);
    expect(find.text('Troca do sifão e vedação.'), findsOneWidget);
    expect(backend.where('POST', '/proposals'), isEmpty);
    await tapKey(tester, 'sendProposal');

    final proposal = backend.only('POST', '/proposals');
    expect(
      proposal.path,
      '/v1/requests/${FakeBackend.openRequestId}/proposals',
    );
    expect(proposal.idempotencyKey, matches(RegExp(r'^[0-9a-f-]{36}$')));
    final sentPrice = proposal.json['price'] as Map<String, dynamic>;
    expect(sentPrice['amountCents'], isA<int>());
    expect(sentPrice['amountCents'], 150000);
    expect(sentPrice['currency'], 'MZN');
    expect(proposal.json['description'], 'Troca do sifão e vedação.');
    expect(proposal.json['leadTimeDays'], 3);

    // --- "Propostas": a enviada aparece ----------------------------------
    expect(find.text(strings.provider_work_mine_title), findsOneWidget);
    expect(find.text('Reparar torneira da cozinha'), findsOneWidget);
    expect(find.text(planPrice), findsOneWidget);
    expect(find.text(strings.proposalStatusSent), findsOneWidget);
    expect(backend.where('GET', '/v1/proposals/me'), isNotEmpty);

    expectHermetic(backend);
  });
}
