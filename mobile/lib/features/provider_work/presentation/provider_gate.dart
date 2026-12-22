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
Widget providerErrorView(Object error, VoidCallback retry) =>
    isProviderGated(error)
        ? ProviderGateState(error: error)
        : ErrorState(error: error, onRetry: retry);

/// "Subscrição inativa ou perfil por aprovar", com a ação certa: se o
/// servidor disse `subscription-required` leva à subscrição; caso contrário
/// (perfil por aprovar) ao perfil. A outra ação fica disponível, secundária.
class ProviderGateState extends StatelessWidget {
  const ProviderGateState({required this.error, super.key});

  final Object error;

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
      onPressed: () => context.push(subscriptionPath),
    );
    final toProfile = AppButton(
      key: const Key('gateProfileAction'),
      label: l10n.provider_work_gate_profile_action,
      icon: Icons.person_outline_rounded,
      variant:
          subscription ? AppButtonVariant.outline : AppButtonVariant.primary,
      expand: true,
      onPressed: () => context.push(myProviderProfilePath),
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
          ],
        ),
      ),
    );
  }
}
