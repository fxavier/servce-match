import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/provider_work/presentation/inbox_screen.dart';
import 'package:mobile/features/provider_work/presentation/my_proposals_screen.dart';
import 'package:mobile/features/provider_work/presentation/provider_gate.dart';
import 'package:mobile/features/provider_work/presentation/request_detail_screen.dart';
import 'package:mobile/features/provider_work/presentation/send_proposal_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../../test/features/provider_work/provider_work_test_kit.dart';
import '../golden_harness.dart';

List<Override> _overrides(ServiMatchApi api) => [
  serviMatchApiProvider.overrideWithValue(api),
  isOnlineProvider.overrideWithValue(true),
];

/// Goldens do trabalho do prestador: pedidos, detalhe (zona), envio e
/// pré-visualização, as minhas propostas e o estado de *gating* (403).
void main() {
  final requests = [
    request('r1'),
    request(
      'r2',
      title:
          'Instalação de ar condicionado numa sala com cerca de quarenta metros quadrados',
      urgency: UrgencyLevel.normal,
    ),
    request('r3', title: 'Pintura exterior', urgency: UrgencyLevel.urgent),
  ];

  final inbox = fakeApi();
  when(() => inbox.listProviderInbox(cursor: null)).thenAnswer(
    (_) async => ServiceRequestPage(items: requests, page: const PageMeta()),
  );
  goldenMatrix(
    'provider_inbox',
    () => const InboxScreen(),
    scrollable: false,
    overrides: _overrides(inbox),
  );

  final gated = fakeApi();
  when(
    () => gated.listProviderInbox(cursor: null),
  ).thenThrow(subscriptionRequired);
  goldenMatrix(
    'provider_inbox_gated',
    () => const InboxScreen(),
    scrollable: false,
    overrides: _overrides(gated),
  );

  goldenMatrix(
    'provider_gate_profile',
    () => const ProviderGateState(error: notApproved),
  );

  final detail = fakeApi();
  when(() => detail.getRequest('r1')).thenAnswer((_) async => request('r1'));
  goldenMatrix(
    'provider_request_detail',
    () => const RequestDetailScreen(requestId: 'r1'),
    scrollable: false,
    overrides: _overrides(detail),
  );

  final send = fakeApi();
  when(() => send.getRequest('r1')).thenAnswer((_) async => request('r1'));
  goldenMatrix(
    'provider_send_form',
    () => const SendProposalScreen(requestId: 'r1'),
    scrollable: false,
    overrides: _overrides(send),
  );

  goldenMatrix(
    'provider_send_preview',
    () => ProposalPreviewCard(
      body: CreateProposal(
        price: const Money(amountCents: 120050, currency: 'MZN'),
        description: 'Troca da torneira e vedação, material incluído.',
        leadTimeDays: 2,
        validUntil: DateTime.utc(2026, 3, 20, 21, 59, 59),
      ),
    ),
  );

  final mine = fakeApi();
  when(() => mine.listMyProposals(cursor: null)).thenAnswer(
    (_) async => ProposalPage(
      items: [
        proposal('p1', requestId: 'r1'),
        proposal(
          'p2',
          requestId: 'r2',
          cents: 123456789,
          status: ProposalStatus.accepted,
        ),
        proposal('p3', requestId: 'r-unknown', status: ProposalStatus.expired),
      ],
      page: const PageMeta(),
    ),
  );
  when(() => mine.getRequest('r1')).thenAnswer((_) async => request('r1'));
  when(() => mine.getRequest('r2')).thenAnswer(
    (_) async => request(
      'r2',
      title:
          'Instalação de ar condicionado numa sala com cerca de quarenta metros quadrados',
    ),
  );
  when(() => mine.getRequest('r-unknown')).thenThrow(subscriptionRequired);
  goldenMatrix(
    'provider_my_proposals',
    () => const MyProposalsScreen(),
    scrollable: false,
    overrides: _overrides(mine),
  );
}
