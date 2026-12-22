import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/request_repository.dart';
import 'create_request_draft.dart';

class CreateRequestController
    extends AutoDisposeAsyncNotifier<ServiceRequest?> {
  @override
  FutureOr<ServiceRequest?> build() => null;

  /// [idempotencyKey]: a chave do rascunho (ver
  /// `CreateRequestDraftController.keyForSubmit`), igual em cada retry.
  /// [createdRequestId]: ver `RequestRepository.createAndPublish`. [draft] é o
  /// conteúdo enviado: o id criado regista-se nele (ver `markCreated`). O
  /// notificador do rascunho apanha-se já, antes de qualquer `await`: sair do
  /// ecrã a meio do envio descarta este controlador, mas não perde o registo.
  Future<void> submit(
    CreateServiceRequest input, {
    required String idempotencyKey,
    String? createdRequestId,
    CreateRequestDraft? draft,
  }) async {
    final notifier = ref.read(createRequestDraftProvider.notifier);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(requestRepositoryProvider)
          .createAndPublish(
            input,
            idempotencyKey: idempotencyKey,
            createdRequestId: createdRequestId,
            onCreated:
                draft == null ? null : (id) => notifier.markCreated(id, draft),
          ),
    );
    final error = state.error;
    if (error != null) notifier.settleSubmit(error);
  }
}

final createRequestControllerProvider =
    AutoDisposeAsyncNotifierProvider<CreateRequestController, ServiceRequest?>(
      CreateRequestController.new,
    );
