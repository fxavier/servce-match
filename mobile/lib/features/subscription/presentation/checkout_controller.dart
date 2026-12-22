import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/problem_mapping.dart';
import '../../../shared/idempotency/intent_key.dart';
import '../../../shared/polling/app_poller.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../data/subscription_repository.dart';
import 'subscription_providers.dart';

/// Estado do "pagar agora" por push USSD.
sealed class CheckoutState {
  const CheckoutState();
}

class CheckoutIdle extends CheckoutState {
  const CheckoutIdle();
}

class CheckoutSubmitting extends CheckoutState {
  const CheckoutSubmitting();
}

/// Push enviado (ou já havia um vivo): à espera de confirmação no telemóvel.
class CheckoutWaiting extends CheckoutState {
  const CheckoutWaiting(this.attempt, this.deadline);
  final ChargeAttempt attempt;
  final DateTime deadline;
}

/// A subscrição passou a `ACTIVE`.
class CheckoutPaid extends CheckoutState {
  const CheckoutPaid();
}

/// A janela de espera terminou sem confirmação: o push expirou.
class CheckoutExpired extends CheckoutState {
  const CheckoutExpired();
}

class CheckoutPayerRejected extends CheckoutState {
  const CheckoutPayerRejected(this.attempt);
  final ChargeAttempt attempt;
}

/// Sem resposta conclusiva do gateway; resolve-se por webhook/reconciliação.
class CheckoutOutcomeUnknown extends CheckoutState {
  const CheckoutOutcomeUnknown();
}

/// `409` com `Retry-After`: limite de pushes. [retryAt] é nulo se o servidor
/// não indicou a espera.
class CheckoutRateLimited extends CheckoutState {
  const CheckoutRateLimited(this.retryAt);
  final DateTime? retryAt;
}

/// `409` sem `Retry-After`: nada a pagar agora (ex. já `ACTIVE`).
class CheckoutNothingToPay extends CheckoutState {
  const CheckoutNothingToPay();
}

/// `409` sem `Retry-After` ao subscrever/mudar de plano: já há um *push* ativo
/// (proteção contra troca de preço). Conclui-se ou espera-se pela expiração.
class CheckoutPushActive extends CheckoutState {
  const CheckoutPushActive();
}

/// Falha sem resposta definitiva (offline, 5xx...). A chave de idempotência
/// mantém-se: "tentar novamente" repete a mesma tentativa.
class CheckoutFailed extends CheckoutState {
  const CheckoutFailed(this.error);
  final Object error;
}

/// Janela máxima de espera pela confirmação do push. O TTL real do push é
/// configuração do servidor (ADR-0018 D17, omissão 15 min) e não consta do
/// contrato: isto é só um limite de UX; o servidor decide sempre o estado.
const Duration kPushWaitWindow = Duration(minutes: 15);

/// Intervalo de consulta de `GET /v1/subscriptions/me` durante a espera.
/// `Duration.zero` desativa o temporizador (testes).
final pushPollIntervalProvider = Provider<Duration>(
  (_) => const Duration(seconds: 5),
);

final checkoutClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

class CheckoutController extends AutoDisposeNotifier<CheckoutState> {
  AppPoller? _poller;

  /// Intenção em curso (subscrever ou pagar agora) com a sua
  /// `Idempotency-Key`, no `IntentKey` partilhado: mantém-se enquanto não
  /// houver resposta definitiva (rede, timeout, 5xx) para que um retry não
  /// duplique o push; descarta-se numa resposta definitiva (sucesso ou 4xx) e
  /// em `reset`. A intenção é `('pay', pagador)` ou `('subscribe', corpo)` e
  /// ambas caducam à janela do push ([kPushWaitWindow]). Só em memória, nunca
  /// registada nem persistida (o corpo de subscrever tem o número).
  late final IntentKey _key = IntentKey(now: _now, ttl: kPushWaitWindow);

  /// A última operação tentada (`'pay'` ou o [CreateSubscription]), à parte
  /// da chave: `retry()` só repete **esta**, nunca outra. `null` quando a
  /// resposta foi definitiva (sucesso ou 4xx) ou depois de `reset`.
  Object? _op;

  @override
  CheckoutState build() {
    ref.onDispose(_stopPolling);
    return const CheckoutIdle();
  }

  DateTime _now() => ref.read(checkoutClockProvider)();

  /// "Pagar agora". REGRA ÚNICA de reutilização da chave: só se reutiliza a
  /// `Idempotency-Key` de uma intenção de pagar anterior se (1) foi criada para
  /// o **mesmo pagador** (mascarado, tal como o servidor o devolveu) e (2) tem
  /// menos que a janela do push ([kPushWaitWindow]). O corpo é vazio e o pagador
  /// é estado do servidor, por isso um corpo igual não prova que seja o mesmo
  /// pedido: noutro caso o servidor repetiria a resposta antiga em cache.
  /// Qualquer outra situação abre uma intenção nova com chave nova.
  Future<void> pay() async {
    if (state is CheckoutSubmitting) return;
    final payer = ref.read(mySubscriptionProvider).valueOrNull?.payer;
    final key = _key.take(('pay', payer));
    _op = 'pay';
    state = const CheckoutSubmitting();
    try {
      final attempt = await ref
          .read(subscriptionRepositoryProvider)
          .payNow(idempotencyKey: key);
      _key.clear(); // resposta definitiva: próxima tentativa é nova
      _op = null;
      _onAttempt(attempt);
    } on Object catch (e) {
      _onFailure(unwrapAppException(e), subscribing: false);
    }
  }

  /// `POST /v1/subscriptions`: uma intenção = uma `Idempotency-Key`, reutilizada
  /// enquanto não houver resposta definitiva e enquanto o pedido for igual.
  Future<void> subscribe(CreateSubscription body) async {
    if (state is CheckoutSubmitting) return;
    final key = _key.take(('subscribe', body));
    _op = body;
    state = const CheckoutSubmitting();
    try {
      final result = await ref
          .read(subscriptionRepositoryProvider)
          .subscribe(body, idempotencyKey: key);
      _key.clear();
      _op = null;
      _onAttempt(
        ChargeAttempt(
          chargeStatus: result.chargeStatus,
          wallet: result.wallet,
          maskedMsisdn: result.maskedMsisdn,
        ),
      );
    } on Object catch (e) {
      _onFailure(unwrapAppException(e), subscribing: true);
    }
  }

  /// Falha: 5xx e falhas sem resposta mantêm a intenção (e a chave) para
  /// repetir; um 4xx é definitivo e descarta-a (`IntentKey.settle`).
  void _onFailure(Object error, {required bool subscribing}) {
    _key.settle(error);
    // Qualquer 4xx (com ou sem problem+json) é definitivo: nada a repetir.
    final status = mapProblem(error).statusCode;
    if (status != null && status >= 400 && status < 500) _op = null;
    if (error is ServerProblemException) {
      final code = error.statusCode ?? error.problem.status;
      if (code < 500) {
        _onConflictOrProblem(error, subscribing: subscribing);
      } else {
        state = CheckoutFailed(error);
      }
    } else {
      state = CheckoutFailed(error);
    }
  }

  /// Repete a última intenção que falhou sem resposta (mesma chave).
  /// Nunca cai noutra operação: sem operação pendente (resposta definitiva),
  /// não faz nada.
  Future<void> retry() => switch (_op) {
    final CreateSubscription body => subscribe(body),
    'pay' => pay(),
    _ => Future.value(),
  };

  /// Depois de um push expirado: nova intenção (chave nova) de cobrança.
  Future<void> requestNewPayment() {
    reset();
    return pay();
  }

  void _onAttempt(ChargeAttempt attempt) {
    switch (attempt.chargeStatus) {
      case ChargeAttemptStatus.pushSent:
      case ChargeAttemptStatus.alreadyPending:
        state = CheckoutWaiting(attempt, _now().add(kPushWaitWindow));
        _startPolling();
      case ChargeAttemptStatus.payerRejected:
        state = CheckoutPayerRejected(attempt);
      case ChargeAttemptStatus.outcomeUnknown:
      case ChargeAttemptStatus.unknown:
        state = const CheckoutOutcomeUnknown();
    }
    ref.invalidate(mySubscriptionProvider);
  }

  void _onConflictOrProblem(
    ServerProblemException e, {
    bool subscribing = false,
  }) {
    final conflict = (e.statusCode ?? e.problem.status) == 409;
    if (conflict && e.type.endsWith('/idempotency-key-conflict')) {
      // A chave já serviu para outro pedido: não é "push em curso".
      state = CheckoutFailed(e);
    } else if (conflict) {
      final wait = e.retryAfter;
      if (wait != null) {
        state = CheckoutRateLimited(_now().add(wait));
      } else if (subscribing) {
        state = const CheckoutPushActive();
        ref.invalidate(mySubscriptionProvider);
      } else {
        state = const CheckoutNothingToPay();
        ref.invalidate(mySubscriptionProvider);
      }
    } else {
      state = CheckoutFailed(e);
    }
  }

  /// Consulta periódica só com a app em primeiro plano (`AppPoller`).
  void _startPolling() {
    _stopPolling();
    final interval = ref.read(pushPollIntervalProvider);
    if (interval == Duration.zero) return;
    _poller = AppPoller(
      interval: interval,
      callback: checkNow,
      runOnResume: true,
    )..start();
  }

  void _stopPolling() {
    _poller?.dispose();
    _poller = null;
  }

  /// Consulta o estado do servidor durante a espera: `ACTIVE` = pago; passada
  /// a janela sem confirmação = push expirado. Erros transitórios (offline)
  /// ignoram-se: a próxima consulta tenta de novo.
  Future<void> checkNow() async {
    final current = state;
    if (current is! CheckoutWaiting) return;
    try {
      final sub = await ref.read(subscriptionRepositoryProvider).getMine();
      if (state is! CheckoutWaiting) return;
      if (sub?.status == SubscriptionStatus.active) {
        _stopPolling();
        state = const CheckoutPaid();
        ref.invalidate(mySubscriptionProvider);
        return;
      }
    } on Object {
      // transitório: mantém a espera
    }
    if (state is CheckoutWaiting && !_now().isBefore(current.deadline)) {
      _stopPolling();
      state = const CheckoutExpired();
      ref.invalidate(mySubscriptionProvider);
    }
  }

  /// Volta ao início (ex. depois de expirar ou de uma recusa) para uma
  /// tentativa nova, com chave nova.
  void reset() {
    _stopPolling();
    _key.clear();
    _op = null;
    state = const CheckoutIdle();
  }
}

final checkoutControllerProvider =
    AutoDisposeNotifierProvider<CheckoutController, CheckoutState>(
      CheckoutController.new,
    );
