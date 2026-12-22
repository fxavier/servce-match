import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../customer_flow/data/customer_flow_repository.dart';
import '../../customer_flow/domain/action_state.dart';
import '../../../shared/idempotency/intent_key.dart';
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

/// Aceitar uma proposta do pedido. Uma `Idempotency-Key` por proposta (a
/// intenção "aceitar esta"), reutilizada nos retries e descartada quando o
/// servidor responde de forma definitiva.
class AcceptProposalController
    extends AutoDisposeFamilyNotifier<ActionState, String> {
  final _keys = <String, IntentKey>{};

  @override
  ActionState build(String requestId) => const ActionState();

  Future<bool> accept(String proposalId) async {
    if (state.busy) return false;
    final key = _keys.putIfAbsent(proposalId, IntentKey.new);
    state = ActionState(busy: true, target: proposalId);
    try {
      await ref
          .read(customerFlowRepositoryProvider)
          .acceptProposal(proposalId, idempotencyKey: key.take());
      key.clear();
      // O servidor decidiu: pedido CONFIRMED e restantes propostas
      // SUPERSEDED. Relê-se tudo em vez de adivinhar.
      ref.invalidate(requestDetailProvider(arg));
      await ref.read(proposalsProvider(arg)).refresh();
      state = ActionState(done: true, target: proposalId);
      return true;
    } catch (e) {
      key.settle(e);
      state = ActionState(error: e, target: proposalId);
      if (mapProblem(e).kind == ProblemKind.conflict) {
        // Estado mudou no servidor (proposta expirada, pedido já
        // confirmado): mostra a realidade por trás da mensagem.
        ref.invalidate(requestDetailProvider(arg));
        unawaited(ref.read(proposalsProvider(arg)).refresh());
      }
      return false;
    }
  }
}

final acceptProposalProvider = NotifierProvider.autoDispose
    .family<AcceptProposalController, ActionState, String>(
      AcceptProposalController.new,
    );
