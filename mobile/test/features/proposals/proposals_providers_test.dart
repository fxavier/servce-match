import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/proposals/presentation/proposals_providers.dart';
import 'package:mobile/shared/pagination/paginated_controller.dart';
import 'package:mocktail/mocktail.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

Proposal _proposal(String id) => Proposal(
  id: id,
  requestId: 'req-1',
  providerId: 'prov-1',
  price: const Money(amountCents: 4500, currency: 'MZN'),
  status: ProposalStatus.sent,
  createdAt: DateTime.utc(2026, 1, 2),
);

void main() {
  late _MockServiMatchApi api;
  late ProviderContainer container;

  setUp(() {
    api = _MockServiMatchApi();
    container = ProviderContainer(
      overrides: [serviMatchApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
  });

  test(
    'lista propostas devolvidas pelo servidor (caminho principal)',
    () async {
      when(() => api.listRequestProposals('req-1', cursor: null)).thenAnswer(
        (_) async => ProposalPage(
          items: [_proposal('p1'), _proposal('p2')],
          page: const PageMeta(),
        ),
      );

      // listen: o provider é autoDispose e tem de viver durante o teste.
      final proposals =
          container.listen(proposalsProvider('req-1'), (_, _) {}).read();
      await proposals.initialLoad;

      expect(proposals.status, PaginatedStatus.data);
      expect(proposals.items, hasLength(2));
      expect(proposals.items.first.id, 'p1');
    },
  );

  test('propaga AppException quando o servidor falha (caso de erro)', () async {
    when(
      () => api.listRequestProposals('req-1', cursor: null),
    ).thenThrow(const OfflineException());

    // listen: o provider é autoDispose e tem de viver durante o teste.
    final proposals =
        container.listen(proposalsProvider('req-1'), (_, _) {}).read();
    await proposals.initialLoad;

    expect(proposals.status, PaginatedStatus.error);
    expect(proposals.error, isA<OfflineException>());
  });
}
