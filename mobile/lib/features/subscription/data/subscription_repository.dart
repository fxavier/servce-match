import 'package:dio/dio.dart' show DioException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';

/// Sobre o cliente gerado: estado da subscrição, pagador e "pagar agora"
/// (ADR-0018). Converte `DioException` em `AppException` para a UI.
class SubscriptionRepository {
  SubscriptionRepository(this._ref);

  final Ref _ref;

  /// `null` quando o prestador nunca subscreveu (`404` no contrato — não
  /// existe um valor `NONE` no enum).
  Future<Subscription?> getMine() async {
    try {
      return await _ref.read(serviMatchApiProvider).getMySubscription();
    } on DioException catch (e) {
      final error = unwrapAppException(e);
      if (_isNotFound(error)) return null;
      throw error;
    }
  }

  /// `PUT /v1/subscriptions/me/payer`. A resposta traz o número mascarado.
  Future<Subscription> changePayer(PayerAccount payer) async {
    try {
      return await _ref.read(serviMatchApiProvider).changeMyPayer(payer);
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  /// `POST /v1/subscriptions/me/payments`. A mesma [idempotencyKey] tem de
  /// ser reutilizada nas repetições da mesma tentativa.
  Future<ChargeAttempt> payNow({required String idempotencyKey}) async {
    try {
      return await _ref
          .read(serviMatchApiProvider)
          .payMySubscriptionNow(idempotencyKey: idempotencyKey);
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  /// `GET /v1/subscription-plans` (público): só planos ativos.
  Future<List<SubscriptionPlan>> listPlans() async {
    try {
      return await _ref.read(serviMatchApiProvider).listSubscriptionPlans();
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  /// `POST /v1/subscriptions`. A mesma [idempotencyKey] tem de ser reutilizada
  /// nas repetições da mesma intenção de subscrever. A resposta traz o número
  /// mascarado; o corpo (com o número completo) nunca é registado.
  Future<SubscriptionCheckout> subscribe(
    CreateSubscription body, {
    required String idempotencyKey,
  }) async {
    try {
      return await _ref
          .read(serviMatchApiProvider)
          .createSubscription(body, idempotencyKey: idempotencyKey);
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  /// `POST /v1/subscriptions/me/non-renewal`. O contrato não define
  /// `Idempotency-Key` aqui: declarar duas vezes dá o mesmo estado.
  Future<Subscription> declareNonRenewal() async {
    try {
      return await _ref.read(serviMatchApiProvider).declareNonRenewal();
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  /// `DELETE /v1/subscriptions/me/non-renewal`.
  Future<Subscription> withdrawNonRenewal() async {
    try {
      return await _ref.read(serviMatchApiProvider).withdrawNonRenewal();
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  bool _isNotFound(Object error) => switch (error) {
    ServerProblemException(:final problem) => problem.status == 404,
    UnexpectedApiException(:final statusCode) => statusCode == 404,
    _ => false,
  };
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  SubscriptionRepository.new,
);

/// Planos ativos (`GET /v1/subscription-plans`, público).
final subscriptionPlansProvider =
    FutureProvider.autoDispose<List<SubscriptionPlan>>(
      (ref) => ref.watch(subscriptionRepositoryProvider).listPlans(),
    );
