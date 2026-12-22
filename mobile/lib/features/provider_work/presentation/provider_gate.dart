import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../core/theme/app_tokens.dart';

/// `403` do servidor: subscrição que não concede visibilidade ou perfil por
/// aprovar. A app não decide a elegibilidade — espelha a recusa (ADR-0011).
bool isProviderGated(Object error) =>
    mapProblem(error).kind == ProblemKind.forbidden;

/// Erro de um ecrã do prestador: o `403` vira o estado de produto
/// [ProviderGateState]; o resto, o `ErrorState` comum (offline incluído).
///
/// [onGateReturn] corre quando o prestador volta de subscrever/ver o perfil
/// (ou toca em "Tentar novamente") e deve **invalidar o provider** do ecrã:
/// as abas vivem num `IndexedStack`, por isso sem isto o `403` ficava preso.
/// Por omissão usa [retry].
Widget providerErrorView(
  Object error,
  VoidCallback retry, {
  VoidCallback? onGateReturn,
}) =>
    isProviderGated(error)
        ? ProviderGateState(error: error, onReturn: onGateReturn ?? retry)
        : ErrorState(error: error, onRetry: retry);

/// "Subscrição inativa ou perfil por aprovar", com a ação certa: se o
/// servidor disse `subscription-required` leva à subscrição; caso contrário
/// (perfil por aprovar) ao perfil. A outra ação fica disponível, secundária.
class ProviderGateState extends StatelessWidget {
  const ProviderGateState({required this.error, this.onReturn, super.key});

  final Object error;

  /// Volta a pedir o recurso: ao regressar da rota empurrada e no
  /// "Tentar novamente" (sem ele, o botão não aparece).
  final VoidCallback? onReturn;

  Future<void> _open(BuildContext context, String path) async {
    await context.push<Object?>(path);
    if (context.mounted) onReturn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subscription = mapProblem(error).isSubscriptionRequired;
    final toSubscription = AppButton(
      key: const Key('gateSubscriptionAction'),
      label: l10n.provider_work_gate_subscription_action,
      icon: Icons.workspace_premium_outlined,
      variant:
          subscription ? AppButtonVariant.primary : AppButtonVariant.outline,
      expand: true,
      onPressed: () => _open(context, subscriptionPath),
    );
    final toProfile = AppButton(
      key: const Key('gateProfileAction'),
      label: l10n.provider_work_gate_profile_action,
      icon: Icons.person_outline_rounded,
      variant:
          subscription ? AppButtonVariant.outline : AppButtonVariant.primary,
      expand: true,
      onPressed: () => _open(context, myProviderProfilePath),
    );
    return Semantics(
      liveRegion: true,
      child: EmptyState(
        icon: Icons.lock_outline_rounded,
        title: l10n.provider_work_gate_title,
        description: l10n.provider_work_gate_message,
        action: Column(
          children: [
            if (subscription) toSubscription else toProfile,
            const SizedBox(height: AppSpacing.md),
            if (subscription) toProfile else toSubscription,
            if (onReturn != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton(
                key: const Key('gateRetryAction'),
                label: l10n.commonRetry,
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.ghost,
                expand: true,
                onPressed: onReturn,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
