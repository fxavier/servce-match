import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/subscription_repository.dart';

export '../data/subscription_repository.dart' show subscriptionPlansProvider;

/// Subscrição mais recente do prestador; `null` = nunca subscreveu.
final mySubscriptionProvider = FutureProvider.autoDispose<Subscription?>(
  (ref) => ref.watch(subscriptionRepositoryProvider).getMine(),
);
