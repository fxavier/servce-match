import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/customer_flow/presentation/booking_screen.dart';
import 'package:mobile/features/customer_flow/presentation/my_requests_screen.dart';
import 'package:mobile/features/customer_flow/presentation/review_screen.dart';
import 'package:mobile/features/proposals/presentation/proposals_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../golden_harness.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

ServiceRequest _request(
  String id,
  String title,
  RequestStatus status,
  int proposals,
) => ServiceRequest(
  id: id,
  customerId: 'c1',
  title: title,
  category: const Category(
    id: 'cat',
    slug: 'canalizacao',
    name: 'Canalização',
    active: true,
  ),
  status: status,
  proposalCount: proposals,
  createdAt: DateTime.utc(2026, 1, 12, 9, 30),
);

Proposal _proposal(
  String id,
  String name,
  int cents,
  int days,
  double rating,
  ProposalStatus status,
) => Proposal(
  id: id,
  requestId: 'req-1',
  providerId: 'prov-$id',
  providerSummary: ProviderSummary(
    id: 'prov-$id',
    displayName: name,
    ratingAvg: rating,
    ratingCount: 18,
    verified: true,
  ),
  price: Money(amountCents: cents, currency: 'MZN'),
  leadTimeDays: days,
  description: 'Visita incluída, material à parte.',
  status: status,
  createdAt: DateTime.utc(2026, 1, 13, 14),
);

_MockServiMatchApi _api() {
  final api = _MockServiMatchApi();
  when(
    () => api.listMyRequests(
      status: any(named: 'status'),
      limit: any(named: 'limit'),
      cursor: any(named: 'cursor'),
    ),
  ).thenAnswer(
    (_) async => ServiceRequestPage(
      items: [
        _request('r1', 'Fuga de água na cozinha', RequestStatus.inNegotiation, 3),
        _request('r2', 'Pintar a sala e o corredor', RequestStatus.published, 0),
        _request('r3', 'Instalar ar condicionado', RequestStatus.completed, 2),
      ],
      page: const PageMeta(),
    ),
  );
  when(() => api.getRequest('req-1')).thenAnswer(
    (_) async =>
        _request('req-1', 'Fuga de água na cozinha', RequestStatus.inNegotiation, 3),
  );
  when(() => api.listRequestProposals('req-1', cursor: any(named: 'cursor')))
      .thenAnswer(
    (_) async => ProposalPage(
      items: [
        _proposal('a', 'Canalizações Matola', 450000, 2, 4.6, ProposalStatus.sent),
        _proposal('b', 'João Sitoe, canalizador', 1234500, 5, 4.1, ProposalStatus.sent),
        _proposal('c', 'Hidro Maputo', 380000, 1, 3.8, ProposalStatus.superseded),
      ],
      page: const PageMeta(),
    ),
  );
  BookingDetail booking(bool canReview) => BookingDetail(
    id: 'b1',
    proposalId: 'a',
    scheduledStart: DateTime.utc(2026, 2, 3, 8),
    scheduledEnd: DateTime.utc(2026, 2, 3, 12),
    status: canReview ? BookingStatus.completed : BookingStatus.confirmed,
    completedAt: canReview ? DateTime.utc(2026, 2, 3, 11) : null,
    requestTitle: 'Fuga de água na cozinha',
    counterpartUserId: 'u1',
    counterpartName: 'Canalizações Matola',
    canReview: canReview,
  );
  when(() => api.getBooking('b-open')).thenAnswer((_) async => booking(false));
  when(() => api.getBooking('b-done')).thenAnswer((_) async => booking(true));
  return api;
}

/// Goldens de customer_flow e do ecrã de propostas (claro/escuro ×
/// 360×640/412×915 × texto 1x/2x).
void main() {
  final api = _api();
  final overrides = [
    serviMatchApiProvider.overrideWithValue(api),
    isOnlineProvider.overrideWithValue(true),
  ];

  goldenMatrix(
    'my_requests',
    () => const MyRequestsScreen(),
    scrollable: false,
    overrides: overrides,
  );
  goldenMatrix(
    'proposals_accept',
    () => const ProposalsScreen(requestId: 'req-1'),
    scrollable: false,
    overrides: overrides,
  );
  goldenMatrix(
    'booking_open',
    () => const BookingScreen(bookingId: 'b-open'),
    scrollable: false,
    overrides: overrides,
  );
  goldenMatrix(
    'booking_review_cta',
    () => const BookingScreen(bookingId: 'b-done'),
    scrollable: false,
    overrides: overrides,
  );
  goldenMatrix(
    'review_form',
    () => const ReviewScreen(bookingId: 'b-done'),
    scrollable: false,
    overrides: overrides,
  );
}
