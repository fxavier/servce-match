import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/subscription_repository.dart';
import 'subscription_providers.dart';

/// `PUT /v1/subscriptions/me/payer`. O estado é a subscrição devolvida (com o
/// número mascarado); o número completo nunca é guardado nem registado.
class PayerController extends AutoDisposeAsyncNotifier<Subscription?> {
  @override
  FutureOr<Subscription?> build() => null;

  Future<bool> save(PayerAccount payer) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(subscriptionRepositoryProvider).changePayer(payer),
    );
    if (state.hasError) return false;
    ref.invalidate(mySubscriptionProvider);
    return true;
  }
}

final payerControllerProvider =
    AutoDisposeAsyncNotifierProvider<PayerController, Subscription?>(
      PayerController.new,
    );
