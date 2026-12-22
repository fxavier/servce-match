import '../../core/network/problem_mapping.dart';
import '../../l10n/generated/app_localizations.dart';

const _mb = 1024 * 1024;

/// Mensagem pt para um erro já mapeado, igual em todas as lanes (403 de
/// *gating*, 422 de limite do plano, 409, …).
///
/// Em `422`, `409` e noutros `4xx`, o servidor escreve o motivo (ex. o limite
/// do plano) em `detail` para o utilizador: usa-se esse texto quando existe,
/// com a mensagem genérica como recurso. Em `5xx` (e erros sem resposta) o
/// `detail` pode ser técnico: mostra-se sempre a mensagem da app. Nas
/// restantes categorias a mensagem é sempre a da app.
String problemMessage(AppLocalizations l10n, MappedProblem problem) {
  String withDetail(String fallback) {
    final detail = problem.detail?.trim();
    return detail == null || detail.isEmpty ? fallback : detail;
  }

  return switch (problem.kind) {
    ProblemKind.offline => l10n.commonOfflineMessage,
    ProblemKind.unauthorized => l10n.problemUnauthorized,
    ProblemKind.badRequest => l10n.problemBadRequest,
    ProblemKind.forbidden =>
      problem.isSubscriptionRequired
          ? l10n.problemSubscriptionRequired
          : l10n.problemForbidden,
    ProblemKind.notFound => l10n.problemNotFound,
    ProblemKind.conflict => withDetail(l10n.problemConflict),
    ProblemKind.unprocessable => withDetail(l10n.problemUnprocessable),
    ProblemKind.rateLimited => l10n.problemRateLimited,
    ProblemKind.server =>
      (problem.statusCode ?? 500) >= 500
          ? l10n.problemServer
          : withDetail(l10n.problemServer),
    ProblemKind.uploadTooLarge => switch (problem.maxSizeBytes) {
      final max? when max >= _mb => l10n.problemUploadTooLargeLimit(
        (max ~/ _mb).toString(),
      ),
      _ => l10n.problemUploadTooLarge,
    },
  };
}
