import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/subscription/presentation/checkout_controller.dart';
import 'package:mobile/features/subscription/presentation/non_renewal_controller.dart';
import 'package:mobile/features/subscription/presentation/payer_controller.dart';
import 'package:mobile/features/subscription/presentation/subscription_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockApi extends Mock implements ServiMatchApi {}

class _FakeCreate extends Fake implements CreateSubscription {}

class _FakePayer extends Fake implements PayerAccount {}

const _attempt = ChargeAttempt(
  chargeStatus: ChargeAttemptStatus.pushSent,
  wallet: PaymentWallet.mpesa,
  maskedMsisdn: '+258 84 ••• ••12',
);

Subscription _sub(SubscriptionStatus status) =>
    Subscription(id: 's1', providerId: 'p1', planId: 'pl1', status: status);

/// Reproduz o que o `ErrorInterceptor` anexa a um `DioException`.
DioException _dioError(AppException e) => DioException(
  requestOptions: RequestOptions(path: '/v1/subscriptions/me/payments'),
  error: e,
);

ServerProblemException _problem(int status, {Duration? retryAfter}) =>
    ServerProblemException(
      ProblemDetails(
        title: 'Conflito',
        status: status,
        type: 'https://errors.servimatch.pt/conflict',
      ),
      retryAfter: retryAfter,
    );

void main() {
  late _MockApi api;
  late DateTime now;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(_FakeCreate());
    registerFallbackValue(_FakePayer());
  });

  setUp(() {
    api = _MockApi();
    now = DateTime.utc(2026, 12, 20, 12);
    container = ProviderContainer(
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
        pushPollIntervalProvider.overrideWithValue(Duration.zero),
        checkoutClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    // Mantém o autoDispose vivo durante o teste.
    container.listen(checkoutControllerProvider, (_, _) {});
    when(
      () => api.getMySubscription(),
    ).thenAnswer((_) async => _sub(SubscriptionStatus.pending));
  });

  CheckoutController ctrl() =>
      container.read(checkoutControllerProvider.notifier);
  CheckoutState state() => container.read(checkoutControllerProvider);

  test('push enviado -> espera -> ACTIVE = pago (caminho principal)', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => _attempt);

    await ctrl().pay();

    expect(state(), isA<CheckoutWaiting>());
    expect((state() as CheckoutWaiting).deadline, now.add(kPushWaitWindow));

    when(
      () => api.getMySubscription(),
    ).thenAnswer((_) async => _sub(SubscriptionStatus.active));
    await ctrl().checkNow();

    expect(state(), isA<CheckoutPaid>());
  });

  test(
    'envia Idempotency-Key UUID e reutiliza-a no retry após falha de rede',
    () async {
      final keys = <String?>[];
      var calls = 0;
      when(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String?);
        if (++calls == 1) throw _dioError(const OfflineException());
        return _attempt;
      });

      await ctrl().pay();
      expect(state(), isA<CheckoutFailed>());

      await ctrl().pay(); // mesma tentativa
      expect(state(), isA<CheckoutWaiting>());

      expect(keys, hasLength(2));
      expect(keys[0], isNotNull);
      expect(
        keys[0],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(keys[1], keys[0]);

      // Depois de uma resposta definitiva, a tentativa seguinte tem chave nova.
      ctrl().reset();
      await ctrl().pay();
      expect(keys[2], isNot(keys[0]));
    },
  );

  test('409 com Retry-After = limite de pushes (caso de erro)', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(
      _dioError(_problem(409, retryAfter: const Duration(seconds: 600))),
    );

    await ctrl().pay();

    expect(state(), isA<CheckoutRateLimited>());
    expect(
      (state() as CheckoutRateLimited).retryAt,
      now.add(const Duration(seconds: 600)),
    );
  });

  test('409 sem Retry-After = nada a pagar', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(_dioError(_problem(409)));

    await ctrl().pay();

    expect(state(), isA<CheckoutNothingToPay>());
  });

  test('passada a janela sem confirmação o push expirou', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => _attempt);
    await ctrl().pay();

    now = now.add(kPushWaitWindow).add(const Duration(seconds: 1));
    await ctrl().checkNow();

    expect(state(), isA<CheckoutExpired>());
  });

  test('antes do fim da janela e ainda PENDING continua à espera', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => _attempt);
    await ctrl().pay();

    now = now.add(const Duration(minutes: 5));
    await ctrl().checkNow();

    expect(state(), isA<CheckoutWaiting>());
  });

  test('PAYER_REJECTED e OUTCOME_UNKNOWN não ficam à espera', () async {
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => const ChargeAttempt(
        chargeStatus: ChargeAttemptStatus.payerRejected,
        wallet: PaymentWallet.mpesa,
        maskedMsisdn: '+258 84 ••• ••12',
      ),
    );
    await ctrl().pay();
    expect(state(), isA<CheckoutPayerRejected>());

    ctrl().reset();
    when(
      () => api.payMySubscriptionNow(
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => const ChargeAttempt(
        chargeStatus: ChargeAttemptStatus.outcomeUnknown,
        wallet: PaymentWallet.mpesa,
        maskedMsisdn: '+258 84 ••• ••12',
      ),
    );
    await ctrl().pay();
    expect(state(), isA<CheckoutOutcomeUnknown>());
  });

  group('intenções (subscrever / pagar agora)', () {
    const body = CreateSubscription(
      payerMsisdn: '+258840000012',
      wallet: PaymentWallet.mpesa,
      planId: 'plan-basic',
    );
    const checkout = SubscriptionCheckout(
      subscriptionId: 's1',
      status: SubscriptionStatus.pending,
      wallet: PaymentWallet.mpesa,
      maskedMsisdn: '+258 84 ••• ••12',
      chargeStatus: ChargeAttemptStatus.pushSent,
    );
    final offline = _dioError(const OfflineException());

    test('subscrever offline -> pagar offline -> retry repete o PAGAR, com '
        'chave diferente da de subscrever', () async {
      final subscribeKeys = <String>[];
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        subscribeKeys.add(inv.namedArguments[#idempotencyKey] as String);
        throw offline;
      });
      final payKeys = <String?>[];
      when(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        payKeys.add(inv.namedArguments[#idempotencyKey] as String?);
        if (payKeys.length == 1) throw offline;
        return _attempt;
      });

      await ctrl().subscribe(body);
      expect(state(), isA<CheckoutFailed>());
      await ctrl().pay();
      expect(state(), isA<CheckoutFailed>());
      await ctrl().retry();

      expect(state(), isA<CheckoutWaiting>());
      verify(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      expect(payKeys, hasLength(2));
      expect(payKeys[1], payKeys[0]);
      expect(payKeys[0], isNot(subscribeKeys.single));
    });

    test('5xx mantém a intenção: retry reutiliza a chave', () async {
      final keys = <String>[];
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String);
        if (keys.length == 1) {
          throw _dioError(
            ServerProblemException(
              ProblemDetails(title: 'Erro', status: 503),
              statusCode: 503,
            ),
          );
        }
        return checkout;
      });

      await ctrl().subscribe(body);
      expect(state(), isA<CheckoutFailed>());
      await ctrl().retry();

      expect(state(), isA<CheckoutWaiting>());
      expect(keys[1], keys[0]);
    });

    test('subscrever repetido depois da janela do push: chave nova', () async {
      final keys = <String>[];
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String);
        throw _dioError(
          ServerProblemException(
            ProblemDetails(title: 'Erro', status: 503),
            statusCode: 503,
          ),
        );
      });

      await ctrl().subscribe(body);
      await ctrl().subscribe(body); // dentro da janela: mesma chave
      now = now.add(kPushWaitWindow).add(const Duration(seconds: 1));
      await ctrl().subscribe(body); // horas depois: chave nova

      expect(keys, hasLength(3));
      expect(keys[1], keys[0]);
      expect(keys[2], isNot(keys[0]));
    });

    test('subscrever com 403 sem problem+json: retry não faz nada (nem '
        'cai em pagar agora)', () async {
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenThrow(
        _dioError(const UnexpectedApiException('html', statusCode: 403)),
      );

      await ctrl().subscribe(body);
      expect(state(), isA<CheckoutFailed>());
      await ctrl().retry();

      verify(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      verifyNever(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });

    test('4xx é definitivo: a chave seguinte é nova', () async {
      final keys = <String>[];
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String);
        throw _dioError(
          ServerProblemException(
            ProblemDetails(title: 'Inválido', status: 422),
            statusCode: 422,
          ),
        );
      });

      await ctrl().subscribe(body);
      await ctrl().subscribe(body);

      expect(keys[1], isNot(keys[0]));
    });

    test('409 idempotency-key-conflict não é "push em curso"', () async {
      when(
        () => api.createSubscription(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenThrow(
        _dioError(
          ServerProblemException(
            ProblemDetails(
              title: 'Conflito',
              status: 409,
              type: 'https://errors.servimatch.pt/idempotency-key-conflict',
            ),
            statusCode: 409,
          ),
        ),
      );

      await ctrl().subscribe(body);

      expect(state(), isA<CheckoutFailed>());
    });
  });

  group('chave de "pagar agora" (pagador + janela)', () {
    final offline = _dioError(const OfflineException());
    late List<String?> keys;
    late bool failNext;

    setUp(() {
      keys = [];
      failNext = true;
      when(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String?);
        if (failNext) {
          failNext = false;
          throw offline;
        }
        return _attempt;
      });
    });

    test('retry imediato com o mesmo pagador reutiliza a chave', () async {
      await ctrl().pay();
      await ctrl().pay();
      expect(keys[1], keys[0]);
    });

    test('pagar offline -> mudar pagador -> pagar: chave nova', () async {
      when(
        () => api.changeMyPayer(any()),
      ).thenAnswer((_) async => _sub(SubscriptionStatus.pending));
      await ctrl().pay();
      expect(state(), isA<CheckoutFailed>());

      final saved = await container
          .read(payerControllerProvider.notifier)
          .save(
            const PayerAccount(
              payerMsisdn: '+258860000001',
              wallet: PaymentWallet.emola,
            ),
          );
      expect(saved, isTrue);
      expect(state(), isA<CheckoutIdle>());

      await ctrl().pay();
      expect(keys[1], isNot(keys[0]));
    });

    test('pagador mascarado diferente na subscrição: chave nova', () async {
      const a = MaskedPayer(
        maskedMsisdn: '+258 84 ••• ••12',
        wallet: PaymentWallet.mpesa,
      );
      var payer = a;
      when(() => api.getMySubscription()).thenAnswer(
        (_) async => Subscription(
          id: 's1',
          providerId: 'p1',
          planId: 'pl1',
          status: SubscriptionStatus.pastDue,
          payer: payer,
        ),
      );
      container.listen(mySubscriptionProvider, (_, _) {});
      await container.read(mySubscriptionProvider.future);
      await ctrl().pay();

      payer = const MaskedPayer(
        maskedMsisdn: '+258 86 ••• ••01',
        wallet: PaymentWallet.emola,
      );
      container.invalidate(mySubscriptionProvider);
      await container.read(mySubscriptionProvider.future);
      await ctrl().pay();

      expect(keys[1], isNot(keys[0]));
    });

    test('passada a janela do push: chave nova', () async {
      await ctrl().pay();
      now = now.add(kPushWaitWindow).add(const Duration(seconds: 1));
      await ctrl().pay();
      expect(keys[1], isNot(keys[0]));
    });

    test('statusCode é a autoridade sobre problem.status', () async {
      // Corpo diz 409, resposta HTTP é 503: falha repetível (mantém a chave).
      when(
        () => api.payMySubscriptionNow(
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenThrow(
        _dioError(
          ServerProblemException(
            ProblemDetails(title: 'x', status: 409),
            statusCode: 503,
          ),
        ),
      );
      await ctrl().pay();
      expect(state(), isA<CheckoutFailed>());
    });
  });

  test(
    'declarar duas vezes em simultâneo: o segundo pedido é ignorado',
    () async {
      final completer = Completer<Subscription>();
      when(() => api.declareNonRenewal()).thenAnswer((_) => completer.future);
      final n = container.read(nonRenewalControllerProvider.notifier);
      container.listen(nonRenewalControllerProvider, (_, _) {});

      final first = n.declare();
      final second = await n.declare();
      expect(second, isFalse);
      expect(container.read(nonRenewalControllerProvider).hasError, isFalse);

      completer.complete(_sub(SubscriptionStatus.active));
      expect(await first, isTrue);
    },
  );
}
