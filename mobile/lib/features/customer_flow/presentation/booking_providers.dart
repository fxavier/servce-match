import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/customer_flow_repository.dart';
import '../domain/action_state.dart';
import '../domain/intent_key.dart';

final bookingProvider = FutureProvider.autoDispose
    .family<BookingDetail, String>(
      (ref, bookingId) =>
          ref.watch(customerFlowRepositoryProvider).getBooking(bookingId),
    );

/// "Concluir serviço": uma `Idempotency-Key` por intenção, reutilizada nos
/// retries sem resposta definitiva.
class CompleteBookingController
    extends AutoDisposeFamilyNotifier<ActionState, String> {
  final _key = IntentKey();

  @override
  ActionState build(String bookingId) => const ActionState();

  Future<bool> complete() async {
    if (state.busy) return false;
    state = const ActionState(busy: true);
    try {
      await ref
          .read(customerFlowRepositoryProvider)
          .completeBooking(arg, idempotencyKey: _key.take());
      _key.clear();
      ref.invalidate(bookingProvider(arg));
      state = const ActionState(done: true);
      return true;
    } catch (e) {
      _key.settle(e);
      state = ActionState(error: e);
      return false;
    }
  }
}

final completeBookingProvider = NotifierProvider.autoDispose
    .family<CompleteBookingController, ActionState, String>(
      CompleteBookingController.new,
    );

/// Enviar a avaliação (1–5 + comentário opcional).
class ReviewController extends AutoDisposeFamilyNotifier<ActionState, String> {
  final _key = IntentKey();
  String? _intent;

  @override
  ActionState build(String bookingId) => const ActionState();

  Future<bool> submit({
    required String targetId,
    required int rating,
    String? comment,
  }) async {
    if (state.busy) return false;
    final trimmed = comment?.trim();
    // Outro conteúdo = outra intenção: chave nova.
    final intent = '$targetId|$rating|$trimmed';
    if (_intent != intent) _key.clear();
    _intent = intent;
    state = const ActionState(busy: true);
    try {
      await ref
          .read(customerFlowRepositoryProvider)
          .createReview(
            CreateReview(
              bookingId: arg,
              targetId: targetId,
              rating: rating,
              comment: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
            ),
            idempotencyKey: _key.take(),
          );
      _key.clear();
      ref.invalidate(bookingProvider(arg));
      state = const ActionState(done: true);
      return true;
    } catch (e) {
      _key.settle(e);
      state = ActionState(error: e);
      return false;
    }
  }
}

final reviewControllerProvider = NotifierProvider.autoDispose
    .family<ReviewController, ActionState, String>(ReviewController.new);
