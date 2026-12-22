import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/subscription/presentation/checkout_controller.dart';
import 'package:mobile/features/subscription/presentation/subscription_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mobile/shared/widgets/app_button.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockApi extends Mock implements ServiMatchApi {}

class _FakePayer extends Fake implements PayerAccount {}

final _now = DateTime.utc(2026, 12, 20, 12);

const _payer = MaskedPayer(
  maskedMsisdn: '+258 84 ••• ••12',
  wallet: PaymentWallet.mpesa,
);

Subscription _sub({
  SubscriptionStatus status = SubscriptionStatus.pastDue,
  DateTime? graceEndsAt,
  MaskedPayer? payer = _payer,
}) => Subscription(
  id: 's1',
  providerId: 'p1',
  planId: 'pl1',
  status: status,
  agreedPrice: const Money(amountCents: 150000, currency: 'MZN'),
  currentPeriodEnd: DateTime.utc(2026, 12, 25),
  graceEndsAt: graceEndsAt,
  payer: payer,
);

void main() {
  late _MockApi api;

  setUpAll(() async {
    registerFallbackValue(_FakePayer());
    await initializeDateFormatting(kMarketLocale);
  });

  setUp(() => api = _MockApi());

  Future<void> pumpScreen(WidgetTester tester) async {
    await pumpApp(
      tester,
      const SubscriptionScreen(),
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(true),
        pushPollIntervalProvider.overrideWithValue(Duration.zero),
        checkoutClockProvider.overrideWithValue(() => _now),
      ],
    );
    await tester.pumpAndSettle();
  }

  void stubPay(Future<ChargeAttempt> Function() answer) => when(
    () =>
        api.payMySubscriptionNow(idempotencyKey: any(named: 'idempotencyKey')),
  ).thenAnswer((_) => answer());

  testWidgets('mostra preço em MZN, pagador mascarado e graça terminada', (
    tester,
  ) async {
    when(() => api.getMySubscription()).thenAnswer(
      (_) async => _sub(graceEndsAt: _now.subtract(const Duration(hours: 1))),
    );
    await pumpScreen(tester);

    expect(find.textContaining('+258 84 ••• ••12'), findsOneWidget);
    expect(find.textContaining(formatMoney(150000, 'MZN')), findsOneWidget);
    expect(find.byKey(const Key('graceEnded')), findsOneWidget);
    expect(find.byKey(const Key('graceActive')), findsNothing);
  });

  testWidgets('graça futura mostra "em graça"', (tester) async {
    when(() => api.getMySubscription()).thenAnswer(
      (_) async => _sub(graceEndsAt: _now.add(const Duration(hours: 5))),
    );
    await pumpScreen(tester);

    expect(find.byKey(const Key('graceActive')), findsOneWidget);
    expect(find.byKey(const Key('graceEnded')), findsNothing);
  });

  testWidgets('sem subscrição (404) mostra o estado vazio', (tester) async {
    when(() => api.getMySubscription()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/v1/subscriptions/me'),
        error: ServerProblemException(
          ProblemDetails(title: 'Não encontrado', status: 404),
        ),
      ),
    );
    await pumpScreen(tester);

    expect(find.text('Sem subscrição'), findsOneWidget);
    expect(find.byKey(const Key('subscriptionPlansButton')), findsOneWidget);
    expect(find.byKey(const Key('payNowButton')), findsNothing);
  });

  testWidgets('erro offline mostra o estado offline com retry', (tester) async {
    when(() => api.getMySubscription()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/v1/subscriptions/me'),
        error: const OfflineException(),
      ),
    );
    await pumpScreen(tester);

    expect(find.text('Sem ligação à internet'), findsWidgets);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('pagar agora: estado de espera após o push', (tester) async {
    when(() => api.getMySubscription()).thenAnswer((_) async => _sub());
    stubPay(
      () async => const ChargeAttempt(
        chargeStatus: ChargeAttemptStatus.pushSent,
        wallet: PaymentWallet.mpesa,
        maskedMsisdn: '+258 84 ••• ••12',
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('payNowButton')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Confirma no telemóvel'), findsOneWidget);
    // Durante a espera o botão fica desativado (sem duplo envio).
    final button = tester.widget<AppButton>(
      find.byKey(const Key('payNowButton')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('pagar agora: 409 com Retry-After mostra o limite (erro)', (
    tester,
  ) async {
    when(() => api.getMySubscription()).thenAnswer((_) async => _sub());
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/v1/subscriptions/me/payments'),
        error: ServerProblemException(
          ProblemDetails(title: 'Limite', status: 409),
          retryAfter: const Duration(seconds: 600),
        ),
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('payNowButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('checkoutRateLimited')), findsOneWidget);
    expect(find.textContaining('10 minutos'), findsOneWidget);
  });

  testWidgets('sem pagador: pagar agora indisponível; definir pagador envia o '
      'número normalizado e mostra o mascarado', (tester) async {
    var current = _sub(status: SubscriptionStatus.pending, payer: null);
    when(() => api.getMySubscription()).thenAnswer((_) async => current);
    when(() => api.changeMyPayer(any())).thenAnswer((_) async {
      current = _sub(status: SubscriptionStatus.pending);
      return current;
    });
    await pumpScreen(tester);

    expect(find.byKey(const Key('payNowButton')), findsNothing);

    await tester.tap(find.byKey(const Key('changePayerButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payerMsisdnField')),
      '84 000 0012',
    );
    await tester.tap(find.byKey(const Key('payerSaveButton')));
    await tester.pumpAndSettle();

    final sent =
        verify(() => api.changeMyPayer(captureAny())).captured.single
            as PayerAccount;
    expect(sent.payerMsisdn, '+258840000012');
    expect(sent.wallet, PaymentWallet.mpesa);
    expect(find.textContaining('+258 84 ••• ••12'), findsOneWidget);
    expect(find.byKey(const Key('payNowButton')), findsOneWidget);
  });

  testWidgets('número pagador inválido não chega à API', (tester) async {
    when(() => api.getMySubscription()).thenAnswer(
      (_) async => _sub(status: SubscriptionStatus.pending, payer: null),
    );
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('changePayerButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payerMsisdnField')),
      '810000012',
    );
    await tester.tap(find.byKey(const Key('payerSaveButton')));
    await tester.pumpAndSettle();

    verifyNever(() => api.changeMyPayer(any()));
    expect(
      find.text('Indica um número móvel válido de Moçambique (82 a 87).'),
      findsOneWidget,
    );
  });

  testWidgets('substituir o pagador pede confirmação; cancelar não grava', (
    tester,
  ) async {
    when(() => api.getMySubscription()).thenAnswer((_) async => _sub());
    when(() => api.changeMyPayer(any())).thenAnswer((_) async => _sub());
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('changePayerButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payerMsisdnField')),
      '86 123 4567',
    );
    await tester.tap(find.byKey(const Key('wallet_emola')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('payerSaveButton')));
    await tester.pumpAndSettle();

    expect(find.text('Alterar o número pagador?'), findsOneWidget);
    expect(find.textContaining('+258861234567 (e-Mola)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmSheetCancel')));
    await tester.pumpAndSettle();
    verifyNever(() => api.changeMyPayer(any()));

    await tester.tap(find.byKey(const Key('payerSaveButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();

    final sent =
        verify(() => api.changeMyPayer(captureAny())).captured.single
            as PayerAccount;
    expect(sent.wallet, PaymentWallet.emola);
    expect(find.text('Pagador atualizado.'), findsOneWidget);
  });
}
