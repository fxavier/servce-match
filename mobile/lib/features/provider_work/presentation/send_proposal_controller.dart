import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/idempotency/intent_key.dart';
import '../data/provider_work_repository.dart';
import 'provider_work_providers.dart';

/// Estado de uma intenção de enviar um orçamento.
sealed class SendProposalState {
  const SendProposalState();
}

class SendIdle extends SendProposalState {
  const SendIdle();
}

class SendSubmitting extends SendProposalState {
  const SendSubmitting();
}

/// Falha. A UI ramifica por `mapProblem(error)`: `403` é o estado de
/// *gating*, o resto mostra a mensagem com "Tentar novamente".
class SendFailed extends SendProposalState {
  const SendFailed(this.error);
  final Object error;
}

class SendDone extends SendProposalState {
  const SendDone(this.proposal);
  final Proposal proposal;
}

/// Envia um orçamento a um pedido.
///
/// Uma `Idempotency-Key` por **intenção**: nasce no primeiro envio, reutiliza-se
/// em cada retry (rede, timeout, toque repetido) e descarta-se com uma resposta
/// definitiva do servidor. Se o conteúdo muda entre tentativas é outra
/// intenção (chave nova). Vive só em memória.
class SendProposalController
    extends AutoDisposeFamilyNotifier<SendProposalState, String> {
  final _key = IntentKey();

  @override
  SendProposalState build(String requestId) => const SendIdle();

  Future<void> send(CreateProposal body) async {
    if (state is SendSubmitting || state is SendDone) return;
    final key = _key.take(body);
    state = const SendSubmitting();
    try {
      final proposal = await ref
          .read(providerWorkRepositoryProvider)
          .createProposal(arg, body, idempotencyKey: key);
      _key.clear();
      ref
        ..invalidate(providerInboxProvider)
        ..invalidate(myProposalsProvider);
      state = SendDone(proposal);
    } on Object catch (e) {
      // Resposta definitiva (4xx): a próxima tentativa é nova. Um 5xx ou
      // falha de rede é inconclusivo (pode ter gravado): mantém-se a chave.
      _key.settle(e);
      final error = unwrapAppException(e);
      state = SendFailed(error);
    }
  }
}

final sendProposalProvider = NotifierProvider.autoDispose
    .family<SendProposalController, SendProposalState, String>(
      SendProposalController.new,
    );
