import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/subscription_repository.dart';

/// Subscrição mais recente do prestador; `null` = nunca subscreveu.
final mySubscriptionProvider = FutureProvider.autoDispose<Subscription?>(
  (ref) => ref.watch(subscriptionRepositoryProvider).getMine(),
);

/// Planos ativos (`GET /v1/subscription-plans`, público).
final subscriptionPlansProvider =
    FutureProvider.autoDispose<List<SubscriptionPlan>>(
      (ref) => ref.watch(subscriptionRepositoryProvider).listPlans(),
    );
