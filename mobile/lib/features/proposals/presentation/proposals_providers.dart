import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/proposal_repository.dart';

final requestDetailProvider = FutureProvider.autoDispose
    .family<ServiceRequest, String>(
      (ref, requestId) =>
          ref.watch(proposalRepositoryProvider).getRequest(requestId),
    );

/// Propostas de um pedido, acumuladas página a página (cursor).
class ProposalsController
    extends AutoDisposeFamilyAsyncNotifier<ProposalPage, String> {
  bool _loadingMore = false;

  @override
  Future<ProposalPage> build(String requestId) =>
      ref.watch(proposalRepositoryProvider).listProposals(requestId);

  bool get hasMore => state.valueOrNull?.page.nextCursor != null;

  /// Junta a página seguinte. Idempotente enquanto um pedido está em curso.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    final cursor = current?.page.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final next = await ref
          .read(proposalRepositoryProvider)
          .listProposals(arg, cursor: cursor);
      state = AsyncData(
        ProposalPage(items: [...current.items, ...next.items], page: next.page),
      );
    } catch (_) {
      // ponytail: falhar a página seguinte não apaga as que já se veem; o
      // rodapé volta a pedir no próximo scroll e o pull-to-refresh recomeça.
    } finally {
      _loadingMore = false;
    }
  }
}

final proposalsProvider = AsyncNotifierProvider.autoDispose
    .family<ProposalsController, ProposalPage, String>(ProposalsController.new);
