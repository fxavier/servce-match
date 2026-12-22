import 'package:flutter/foundation.dart';

import 'app_exception.dart';
import 'generated/models/models.dart';

/// Categoria de um erro de rede/API para a UI ramificar de forma uniforme
/// (nunca pela mensagem). Cobre os códigos que o contrato declara.
enum ProblemKind {
  /// Sem ligação (ou timeout de rede).
  offline,

  /// `401` — sessão expirada (o `AuthInterceptor` já tentou o refresh).
  unauthorized,

  /// `400`.
  badRequest,

  /// `403` — sem permissão; com [MappedProblem.isSubscriptionRequired] é o
  /// *gating* por subscrição (estado de produto, leva ao ecrã de subscrição).
  forbidden,

  /// `404`.
  notFound,

  /// `409` — estado inválido; com [MappedProblem.retryAfter] é o limite de
  /// pushes de pagamento.
  conflict,

  /// `422` — validação de negócio (ex. limite do plano).
  unprocessable,

  /// `429`.
  rateLimited,

  /// Qualquer outra falha do servidor ou resposta inesperada; mostra o
  /// [MappedProblem.correlationId] para o suporte.
  server,

  /// Upload recusado no dispositivo por exceder o tamanho máximo
  /// ([MappedProblem.maxSizeBytes]).
  uploadTooLarge,
}

/// Um erro lido uma só vez: o que as lanes precisam para decidir o ecrã.
@immutable
class MappedProblem {
  const MappedProblem({
    required this.kind,
    this.statusCode,
    this.type,
    this.title,
    this.detail,
    this.fieldErrors = const [],
    this.correlationId,
    this.retryAfter,
    this.maxSizeBytes,
  });

  final ProblemKind kind;
  final int? statusCode;

  /// `type` do Problem Details (`https://errors.servimatch.pt/...`).
  final String? type;
  final String? title;
  final String? detail;
  final List<ProblemFieldError> fieldErrors;

  /// Identificador de correlação para citar ao suporte (nunca PII).
  final String? correlationId;

  /// Espera pedida pelo servidor (`Retry-After`).
  final Duration? retryAfter;

  /// Limite de tamanho (só com [ProblemKind.uploadTooLarge], se conhecido).
  final int? maxSizeBytes;

  /// `403` com `type` `subscription-required`: o prestador precisa de uma
  /// subscrição que conceda visibilidade.
  bool get isSubscriptionRequired =>
      kind == ProblemKind.forbidden &&
      type == 'https://errors.servimatch.pt/subscription-required';
}

ProblemKind _kindForStatus(int? status) => switch (status) {
  400 => ProblemKind.badRequest,
  401 => ProblemKind.unauthorized,
  403 => ProblemKind.forbidden,
  404 => ProblemKind.notFound,
  409 => ProblemKind.conflict,
  422 => ProblemKind.unprocessable,
  429 => ProblemKind.rateLimited,
  _ => ProblemKind.server,
};

/// Converte qualquer erro apanhado num repositório/controlador (incluindo um
/// `DioException` por desembrulhar) num [MappedProblem].
MappedProblem mapProblem(Object error) {
  switch (unwrapAppException(error)) {
    case OfflineException():
      return const MappedProblem(kind: ProblemKind.offline);
    case ServerProblemException(
      :final problem,
      :final correlationId,
      :final retryAfter,
      :final statusCode,
    ):
      // O código HTTP da resposta manda; o `status` do corpo é só recurso.
      final status = statusCode ?? problem.status;
      return MappedProblem(
        kind: _kindForStatus(status),
        statusCode: status,
        type: problem.type,
        title: problem.title,
        detail: problem.detail,
        fieldErrors: problem.errors,
        correlationId: correlationId,
        retryAfter: retryAfter,
      );
    case UploadRejectedException(:final maxSizeBytes):
      return MappedProblem(
        kind: ProblemKind.uploadTooLarge,
        maxSizeBytes: maxSizeBytes,
      );
    case UnexpectedApiException(:final statusCode):
      return MappedProblem(
        kind: _kindForStatus(statusCode),
        statusCode: statusCode,
      );
    default:
      return const MappedProblem(kind: ProblemKind.server);
  }
}
