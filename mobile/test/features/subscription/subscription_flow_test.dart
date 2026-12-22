import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/subscription/presentation/checkout_controller.dart';
import 'package:mobile/features/subscription/presentation/subscription_plans_screen.dart';
import 'package:mobile/features/subscription/presentation/subscription_screen.dart';
import 'package:mobile/features/subscription/subscription_paths.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockApi extends Mock implements ServiMatchApi {}

class _FakePayer extends Fake implements PayerAccount {}

class _FakeCreate extends Fake implements CreateSubscription {}

final _t0 = DateTime.utc(2026, 12, 20, 12);

const _basic = SubscriptionPlan(
  id: 'plan-basic',
  code: 'basic',
  name: 'Básico',
  price: Money(amountCents: 150000, currency: 'MZN'),
  interval: PlanInterval.monthly,
  maxCategories: 3,
  maxAreas: 1,
  active: true,
);

const _pro = SubscriptionPlan(
  id: 'plan-pro',
  code: 'professional',
  name: 'Profissional',
  price: Money(amountCents: 350000, currency: 'MZN'),
  interval: PlanInterval.monthly,
  rankingBoost: 5,
  hasBadge: true,
  active: true,
);

const _masked = MaskedPayer(
  maskedMsisdn: '+258 84 ••• ••12',
  wallet: PaymentWallet.mpesa,
);

Subscription _sub({
  SubscriptionStatus status = SubscriptionStatus.pending,
  bool? cancelAtPeriodEnd,
}) => Subscription(
  id: 's1',
  providerId: 'p1',
  planId: 'plan-basic',
  status: status,
  agreedPrice: const Money(amountCents: 150000, currency: 'MZN'),
  currentPeriodEnd: DateTime.utc(2027, 1, 20),
  cancelAtPeriodEnd: cancelAtPeriodEnd,
  payer: _masked,
);

DioException _problem(int status, {Duration? retryAfter}) => DioException(
  requestOptions: RequestOptions(path: '/v1/x'),
  error: ServerProblemException(
    ProblemDetails(title: 'Problema', status: status),
    retryAfter: retryAfter,
  ),
);

DioException get _notFound => _problem(404);

const _checkout = SubscriptionCheckout(
  subscriptionId: 's1',
  status: SubscriptionStatus.pending,
  wallet: PaymentWallet.mpesa,
  maskedMsisdn: '+258 84 ••• ••12',
  chargeStatus: ChargeAttemptStatus.pushSent,
);

/// `pumpAndSettle` não termina com a barra de progresso indeterminada da
/// espera pelo push; avança umas tramas em vez disso.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late _MockApi api;
  late DateTime now;
  // `null` = nunca subscreveu (404).
  Subscription? current;

  setUpAll(() async {
    registerFallbackValue(_FakePayer());
    registerFallbackValue(_FakeCreate());
    await initializeDateFormatting(kMarketLocale);
  });

  setUp(() {
    api = _MockApi();
    now = _t0;
    current = null;
    when(() => api.getMySubscription()).thenAnswer((_) async {
      final value = current;
      if (value == null) throw _notFound;
      return value;
    });
    when(
      () => api.listSubscriptionPlans(),
    ).thenAnswer((_) async => const [_basic, _pro]);
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SubscriptionScreen()),
        GoRoute(
          path: subscriptionPlansPath,
          builder: (_, _) => const SubscriptionPlansScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serviMatchApiProvider.overrideWithValue(api),
          isOnlineProvider.overrideWithValue(true),
          pushPollIntervalProvider.overrideWithValue(Duration.zero),
          checkoutClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  Future<void> openPlans(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('subscriptionPlansButton')));
    await tester.pumpAndSettle();
  }

  Future<void> fillPayerAndSend(
    WidgetTester tester, {
    String plan = 'basic',
  }) async {
    await tester.ensureVisible(find.byKey(Key('choosePlan_$plan')));
    await tester.tap(find.byKey(Key('choosePlan_$plan')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payerMsisdnField')),
      '84 000 0012',
    );
    await tester.tap(find.byKey(const Key('payerSaveButton')));
    await settle(tester);
  }

  void stubSubscribe(Future<SubscriptionCheckout> Function(String key) answer) {
    when(
      () => api.createSubscription(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (inv) => answer(inv.namedArguments[#idempotencyKey] as String),
    );
  }

  group('planos', () {
    testWidgets('sem subscrição (404) leva aos planos da app, não a um erro', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Sem subscrição'), findsOneWidget);
      expect(find.text('Sem ligação à internet'), findsNothing);

      await openPlans(tester);

      expect(find.text('Planos'), findsOneWidget);
      expect(find.text('Básico'), findsOneWidget);
      expect(find.text('Profissional'), findsOneWidget);
      expect(find.text(formatMoney(150000, 'MZN')), findsOneWidget);
      expect(find.text(formatMoney(350000, 'MZN')), findsOneWidget);
      // Intervalo em português, nunca o valor cru do enum.
      expect(find.text('por mês'), findsNWidgets(2));
      expect(find.textContaining('MONTHLY'), findsNothing);
      expect(find.text('Até 3 categorias'), findsOneWidget);
      expect(find.text('Até 1 zona de atuação'), findsOneWidget);
      expect(find.text('Categorias ilimitadas'), findsOneWidget);
      expect(find.text('Mais destaque nos resultados de pesquisa'), findsOne);
    });

    testWidgets('planos inativos não aparecem; lista vazia tem estado vazio', (
      tester,
    ) async {
      when(
        () => api.listSubscriptionPlans(),
      ).thenAnswer((_) async => [_basic.copyWith(active: false)]);
      await pump(tester);
      await openPlans(tester);

      expect(find.text('Sem planos disponíveis'), findsOneWidget);
      expect(find.byKey(const Key('choosePlan_basic')), findsNothing);
    });

    testWidgets('offline nos planos mostra o estado offline com retry', (
      tester,
    ) async {
      when(() => api.listSubscriptionPlans()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/v1/subscription-plans'),
          error: const OfflineException(),
        ),
      );
      await pump(tester);
      await openPlans(tester);

      expect(find.text('Sem ligação à internet'), findsWidgets);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });
  });

  group('subscrever', () {
    testWidgets('plano + número + carteira -> a aguardar -> pago', (
      tester,
    ) async {
      String? sentKey;
      stubSubscribe((key) async {
        sentKey = key;
        current = _sub();
        return _checkout;
      });
      final container = await pump(tester);
      await openPlans(tester);

      await tester.ensureVisible(find.byKey(const Key('choosePlan_basic')));
      await tester.tap(find.byKey(const Key('choosePlan_basic')));
      await tester.pumpAndSettle();
      expect(find.text('Subscrever Básico'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wallet_emola')));
      await tester.enterText(
        find.byKey(const Key('payerMsisdnField')),
        '84 000 0012',
      );
      await tester.tap(find.byKey(const Key('payerSaveButton')));
      await settle(tester);

      final body =
          verify(
                () => api.createSubscription(
                  captureAny(),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as CreateSubscription;
      expect(body.planId, 'plan-basic');
      expect(body.payerMsisdn, '+258840000012');
      expect(body.wallet, PaymentWallet.emola);
      expect(sentKey, isNotEmpty);

      // De volta à subscrição: a aguardar, com o número mascarado do servidor.
      expect(find.text('Planos'), findsNothing);
      expect(find.byKey(const Key('checkoutWaiting')), findsOneWidget);
      expect(find.text('Confirma no telemóvel'), findsOneWidget);
      expect(find.textContaining('+258 84 ••• ••12'), findsWidgets);
      expect(find.textContaining('+258840000012'), findsNothing);
      // Janela de 15 minutos (ADR-0018 D17), na hora de Maputo.
      expect(find.textContaining('até 20/12/2026 14:15'), findsOneWidget);

      current = _sub(status: SubscriptionStatus.active);
      await container.read(checkoutControllerProvider.notifier).checkNow();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checkoutPaid')), findsOneWidget);
    });

    testWidgets('janela de 15 minutos esgotada: expirado -> novo pedido com '
        'chave nova', (tester) async {
      final subscribeKeys = <String>[];
      stubSubscribe((key) async {
        subscribeKeys.add(key);
        current = _sub();
        return _checkout;
      });
      final payKeys = <String?>[];
      when(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        payKeys.add(inv.namedArguments[#idempotencyKey] as String?);
        return const ChargeAttempt(
          chargeStatus: ChargeAttemptStatus.pushSent,
          wallet: PaymentWallet.mpesa,
          maskedMsisdn: '+258 84 ••• ••12',
        );
      });
      final container = await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      now = now.add(kPushWaitWindow).add(const Duration(seconds: 1));
      await container.read(checkoutControllerProvider.notifier).checkNow();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checkoutExpired')), findsOneWidget);
      expect(find.text('Pedir novo pagamento'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('checkoutRetryButton')));
      await tester.tap(find.byKey(const Key('checkoutRetryButton')));
      await settle(tester);

      expect(payKeys, hasLength(1));
      expect(payKeys.single, isNot(subscribeKeys.single));
      expect(find.byKey(const Key('checkoutWaiting')), findsOneWidget);
    });

    testWidgets('pagamento recusado oferece novo pedido e mudar de pagador', (
      tester,
    ) async {
      stubSubscribe((_) async {
        current = _sub();
        return _checkout.copyWith(
          chargeStatus: ChargeAttemptStatus.payerRejected,
        );
      });
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.byKey(const Key('checkoutRejected')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('checkoutChangePayerButton')),
      );
      await tester.tap(find.byKey(const Key('checkoutChangePayerButton')));
      await tester.pumpAndSettle();
      expect(find.text('Número pagador'), findsOneWidget);
    });

    testWidgets('409 com Retry-After: limite de pedidos, fica nos planos', (
      tester,
    ) async {
      stubSubscribe(
        (_) async =>
            throw _problem(409, retryAfter: const Duration(minutes: 10)),
      );
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.byKey(const Key('checkoutRateLimited')), findsOneWidget);
      expect(find.textContaining('10 minutos'), findsOneWidget);
      expect(find.text('Planos'), findsOneWidget);
    });

    testWidgets('409 sem Retry-After: já existe um push em curso', (
      tester,
    ) async {
      stubSubscribe((_) async => throw _problem(409));
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.byKey(const Key('checkoutPushActive')), findsOneWidget);
    });

    testWidgets('falha de rede: repetir reutiliza a mesma Idempotency-Key', (
      tester,
    ) async {
      final keys = <String>[];
      stubSubscribe((key) async {
        keys.add(key);
        if (keys.length == 1) {
          throw DioException(
            requestOptions: RequestOptions(path: '/v1/subscriptions'),
            error: const OfflineException(),
          );
        }
        current = _sub();
        return _checkout;
      });
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.byKey(const Key('checkoutFailed')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('checkoutResendButton')));
      await tester.tap(find.byKey(const Key('checkoutResendButton')));
      await settle(tester);

      expect(keys, hasLength(2));
      expect(keys[1], keys[0]);
      expect(find.byKey(const Key('checkoutWaiting')), findsOneWidget);
    });

    testWidgets('422 do servidor mostra o motivo e não oferece repetir', (
      tester,
    ) async {
      stubSubscribe(
        (_) async =>
            throw DioException(
              requestOptions: RequestOptions(path: '/v1/subscriptions'),
              error: ServerProblemException(
                ProblemDetails(
                  title: 'Inválido',
                  status: 422,
                  detail: 'O plano já não está disponível.',
                ),
              ),
            ),
      );
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.text('O plano já não está disponível.'), findsOneWidget);
      expect(find.byKey(const Key('checkoutResendButton')), findsNothing);
    });

    testWidgets('4xx sem problem+json (proxy/WAF) não oferece repetir', (
      tester,
    ) async {
      stubSubscribe(
        (_) async =>
            throw DioException(
              requestOptions: RequestOptions(path: '/v1/subscriptions'),
              error: const UnexpectedApiException('html', statusCode: 403),
            ),
      );
      await pump(tester);
      await openPlans(tester);
      await fillPayerAndSend(tester);

      expect(find.byKey(const Key('checkoutFailed')), findsOneWidget);
      expect(find.byKey(const Key('checkoutResendButton')), findsNothing);
    });

    testWidgets('cancelar a folha do pagador não envia nada', (tester) async {
      await pump(tester);
      await openPlans(tester);
      await tester.ensureVisible(find.byKey(const Key('choosePlan_basic')));
      await tester.tap(find.byKey(const Key('choosePlan_basic')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });
  });

  group('não renovação', () {
    testWidgets('declarar pede confirmação com a data e reflete o servidor', (
      tester,
    ) async {
      current = _sub(
        status: SubscriptionStatus.active,
        cancelAtPeriodEnd: false,
      );
      when(() => api.declareNonRenewal()).thenAnswer((_) async {
        current = _sub(
          status: SubscriptionStatus.active,
          cancelAtPeriodEnd: true,
        );
        return current!;
      });
      await pump(tester);

      await tester.ensureVisible(find.byKey(const Key('nonRenewalButton')));
      await tester.tap(find.byKey(const Key('nonRenewalButton')));
      await tester.pumpAndSettle();

      expect(find.text('Não renovar a subscrição?'), findsOneWidget);
      expect(
        find.textContaining(
          'ativa até ${formatDateTime(DateTime.utc(2027, 1, 20))}',
        ),
        findsOneWidget,
      );
      // Cancelar não chama a API.
      await tester.tap(find.byKey(const Key('confirmSheetCancel')));
      await tester.pumpAndSettle();
      verifyNever(() => api.declareNonRenewal());

      await tester.tap(find.byKey(const Key('nonRenewalButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
      await tester.pumpAndSettle();

      verify(() => api.declareNonRenewal()).called(1);
      expect(find.byKey(const Key('nonRenewalActive')), findsOneWidget);
      expect(find.byKey(const Key('nonRenewalButton')), findsNothing);
      expect(find.text('Retomar renovação'), findsOneWidget);
    });

    testWidgets('retomar a renovação chama o DELETE e volta a "Não renovar"', (
      tester,
    ) async {
      current = _sub(
        status: SubscriptionStatus.active,
        cancelAtPeriodEnd: true,
      );
      when(() => api.withdrawNonRenewal()).thenAnswer((_) async {
        current = _sub(
          status: SubscriptionStatus.active,
          cancelAtPeriodEnd: false,
        );
        return current!;
      });
      await pump(tester);

      expect(find.byKey(const Key('nonRenewalActive')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('resumeRenewalButton')));
      await tester.tap(find.byKey(const Key('resumeRenewalButton')));
      await tester.pumpAndSettle();

      verify(() => api.withdrawNonRenewal()).called(1);
      expect(find.byKey(const Key('nonRenewalActive')), findsNothing);
      expect(find.byKey(const Key('nonRenewalButton')), findsOneWidget);
    });

    testWidgets('409 do servidor na declaração mostra o erro', (tester) async {
      current = _sub(
        status: SubscriptionStatus.active,
        cancelAtPeriodEnd: false,
      );
      when(() => api.declareNonRenewal()).thenThrow(_problem(409));
      await pump(tester);

      await tester.ensureVisible(find.byKey(const Key('nonRenewalButton')));
      await tester.tap(find.byKey(const Key('nonRenewalButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Não renovação registada.'), findsNothing);
    });

    testWidgets('subscrição pendente não oferece "Não renovar"', (
      tester,
    ) async {
      current = _sub();
      await pump(tester);

      expect(find.byKey(const Key('nonRenewalButton')), findsNothing);
    });
  });
}
