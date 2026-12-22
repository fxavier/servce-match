import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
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
  String? _key;
  CreateProposal? _keyedBody;

  @override
  SendProposalState build(String requestId) => const SendIdle();

  Future<void> send(CreateProposal body) async {
    if (state is SendSubmitting || state is SendDone) return;
    if (_keyedBody != body) {
      _key = null;
      _keyedBody = body;
    }
    final key = _key ??= const Uuid().v4();
    state = const SendSubmitting();
    try {
      final proposal = await ref
          .read(providerWorkRepositoryProvider)
          .createProposal(arg, body, idempotencyKey: key);
      _clearIntent();
      ref
        ..invalidate(providerInboxProvider)
        ..invalidate(myProposalsProvider);
      state = SendDone(proposal);
    } on Object catch (e) {
      final error = unwrapAppException(e);
      // Resposta definitiva (4xx: o servidor decidiu): a próxima tentativa é
      // nova. Um 5xx é inconclusivo (pode ter gravado): mantém-se a chave.
      if (error is ServerProblemException &&
          (error.statusCode ?? error.problem.status) < 500) {
        _clearIntent();
      }
      state = SendFailed(error);
    }
  }

  void _clearIntent() {
    _key = null;
    _keyedBody = null;
  }
}

final sendProposalProvider = NotifierProvider.autoDispose
    .family<SendProposalController, SendProposalState, String>(
      SendProposalController.new,
    );
