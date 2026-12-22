import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';

/// Pedidos do cliente, marcação e avaliação sobre o cliente gerado.
class CustomerFlowRepository {
  CustomerFlowRepository(this._ref);

  final Ref _ref;

  Future<ServiceRequestPage> listMyRequests({
    RequestStatus? status,
    String? cursor,
  }) => _ref
      .read(serviMatchApiProvider)
      .listMyRequests(status: status?.outboundValue, cursor: cursor);

  Future<Proposal> acceptProposal(
    String proposalId, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .acceptProposal(proposalId, idempotencyKey: idempotencyKey);

  Future<BookingDetail> getBooking(String bookingId) =>
      _ref.read(serviMatchApiProvider).getBooking(bookingId);

  Future<Booking> completeBooking(
    String bookingId, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .completeBooking(bookingId, idempotencyKey: idempotencyKey);

  Future<Review> createReview(
    CreateReview body, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .createReview(body, idempotencyKey: idempotencyKey);
}

final customerFlowRepositoryProvider = Provider<CustomerFlowRepository>(
  (ref) => CustomerFlowRepository(ref),
);
