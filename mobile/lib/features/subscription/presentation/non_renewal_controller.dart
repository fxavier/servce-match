import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/subscription_repository.dart';
import 'subscription_providers.dart';

/// Declarar / retirar a não renovação (ADR-0015). O estado é só o progresso do
/// pedido; quem manda é o `cancelAtPeriodEnd` que o servidor devolve, e o
/// ecrã relê a subscrição depois de cada resposta.
class NonRenewalController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> declare() =>
      _run(ref.read(subscriptionRepositoryProvider).declareNonRenewal);

  Future<bool> withdraw() =>
      _run(ref.read(subscriptionRepositoryProvider).withdrawNonRenewal);

  Future<bool> _run(Future<Object?> Function() call) async {
    if (state.isLoading) return false;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(call);
    // Mesmo em erro (ex. 409: já não está ativa) o servidor é a autoridade.
    ref.invalidate(mySubscriptionProvider);
    return !state.hasError;
  }
}

final nonRenewalControllerProvider =
    AutoDisposeAsyncNotifierProvider<NonRenewalController, void>(
      NonRenewalController.new,
    );
