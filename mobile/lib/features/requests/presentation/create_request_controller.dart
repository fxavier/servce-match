import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';
import '../data/request_repository.dart';

class CreateRequestController
    extends AutoDisposeAsyncNotifier<ServiceRequest?> {
  @override
  FutureOr<ServiceRequest?> build() => null;

  /// [idempotencyKey]: a chave do rascunho (ver
  /// `CreateRequestDraftController.keyForSubmit`), igual em cada retry.
  Future<void> submit(
    CreateServiceRequest input, {
    required String idempotencyKey,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(requestRepositoryProvider)
          .createAndPublish(input, idempotencyKey: idempotencyKey),
    );
  }
}

final createRequestControllerProvider =
    AutoDisposeAsyncNotifierProvider<CreateRequestController, ServiceRequest?>(
      CreateRequestController.new,
    );
