import 'package:flutter/material.dart';

import '../../core/network/app_exception.dart';
import '../../core/network/problem_mapping.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';
import '../errors/problem_message.dart';
import 'app_button.dart';
import 'empty_state.dart';

/// Erro inline (`ErrorState.tsx`): Problem Details → título e detalhe
/// humanos, "Tentar novamente" e o `correlationId` discreto em mono para o
/// suporte. Sem rede → mensagem de offline, nunca um erro genérico.
class ErrorState extends StatelessWidget {
  const ErrorState({required this.error, this.onRetry, super.key});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    // Um DioException por desembrulhar também chega aqui: o erro de domínio
    // (offline, problem+json) vem anexado.
    final cause = unwrapAppException(error);
    final (icon, title, message, reference) = switch (cause) {
      OfflineException() => (
        Icons.wifi_off_rounded,
        l10n.commonOfflineTitle,
        l10n.commonOfflineMessage,
        null,
      ),
      ServerProblemException(:final problem, :final correlationId) => (
        Icons.warning_amber_rounded,
        problem.title,
        problem.detail ?? l10n.commonGenericErrorMessage,
        correlationId,
      ),
      _ => (
        Icons.warning_amber_rounded,
        l10n.commonGenericErrorTitle,
        // 403/404/409/422/429 sem corpo problem+json ganham a mensagem
        // própria; o resto mantém a genérica.
        switch (mapProblem(cause)) {
          MappedProblem(kind: ProblemKind.server) =>
            l10n.commonGenericErrorMessage,
          final mapped => problemMessage(l10n, mapped),
        },
        null,
      ),
    };

    return Semantics(
      liveRegion: true,
      child: StatePanel(
        borderColor: colors.toneBorder(AppTone.warning),
        background: colors.toneBackground(AppTone.warning),
        iconBackground: colors.surface,
        icon: Icon(
          icon,
          size: AppSizes.icon,
          color: colors.toneBase(AppTone.warning),
        ),
        title: Text(title, style: text.titleLarge, textAlign: TextAlign.center),
        description: Text(
          message,
          style: text.bodyMedium?.copyWith(color: colors.foreground),
          textAlign: TextAlign.center,
        ),
        footer: Column(
          children: [
            if (onRetry != null)
              AppButton(
                key: const Key('errorRetryButton'),
                label: l10n.commonRetry,
                variant: AppButtonVariant.outline,
                onPressed: onRetry,
              ),
            if (reference != null) ...[
              const SizedBox(height: AppSpacing.md),
              SelectableText(
                l10n.errorReference(reference),
                style: AppTypography.reference(colors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
