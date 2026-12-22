import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../data/proposal_repository.dart';

final requestDetailProvider = FutureProvider.autoDispose
    .family<ServiceRequest, String>(
      (ref, requestId) =>
          ref.watch(proposalRepositoryProvider).getRequest(requestId),
    );

/// Propostas de um pedido, acumuladas página a página (cursor) pelo
/// controlador partilhado de paginação.
final proposalsProvider = ChangeNotifierProvider.autoDispose.family<
  PaginatedController<Proposal>,
  String
>((ref, requestId) {
  final repository = ref.watch(proposalRepositoryProvider);
  return PaginatedController<Proposal>(
    fetchPage: (cursor) async {
      final page = await repository.listProposals(requestId, cursor: cursor);
      return PageResult(items: page.items, nextCursor: page.page.nextCursor);
    },
  );
});
