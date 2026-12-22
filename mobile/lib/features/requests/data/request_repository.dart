import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';

/// Sobre o cliente gerado (`core/network/generated`) — não reimplementa
/// chamadas HTTP, só compõe as operações do contrato necessárias ao fluxo
/// "criar pedido" (skill flutter-feature-slice).
class RequestRepository {
  RequestRepository(this._ref);

  final Ref _ref;

  Future<List<Category>> listCategories() =>
      _ref.read(serviMatchApiProvider).listCategories();

  Future<ServiceRequest> getRequest(String requestId) =>
      _ref.read(serviMatchApiProvider).getRequest(requestId);

  /// Cria o pedido em `DRAFT` e publica-o de imediato — no MVP o Cliente
  /// não gere rascunhos, só pedidos publicados (dispara o *matching*).
  /// A [idempotencyKey] é **uma por intenção** (a do rascunho): o chamador
  /// reutiliza-a em cada nova tentativa, para que um retry depois de uma
  /// falha de rede não crie pedidos duplicados.
  ///
  /// Se um envio anterior criou o pedido mas falhou a publicar,
  /// [createdRequestId] é o seu id: só se volta a publicar (sem criar outro).
  /// [onCreated] anuncia o id logo depois de criar, antes de publicar.
  Future<ServiceRequest> createAndPublish(
    CreateServiceRequest input, {
    required String idempotencyKey,
    String? createdRequestId,
    void Function(String requestId)? onCreated,
  }) async {
    final api = _ref.read(serviMatchApiProvider);
    if (createdRequestId != null) {
      try {
        return await api.publishRequest(createdRequestId);
      } catch (e) {
        // 409 no retry: a publicação anterior pode ter chegado ao servidor
        // (timeout na resposta). Lê o recurso: se já não é DRAFT, é sucesso.
        if (mapProblem(e).kind != ProblemKind.conflict) rethrow;
        final current = await api.getRequest(createdRequestId);
        if (current.status == RequestStatus.draft) rethrow;
        return current;
      }
    }
    final draft = await api.createRequest(
      input,
      idempotencyKey: idempotencyKey,
    );
    onCreated?.call(draft.id);
    return api.publishRequest(draft.id);
  }
}

final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => RequestRepository(ref),
);

final categoriesProvider = FutureProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(requestRepositoryProvider).listCategories(),
);
