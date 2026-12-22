import 'package:flutter/material.dart';

import '../../core/network/generated/models/models.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'status_badge.dart';

/// Progresso do pedido Rascunho → Concluído (`RequestStatusStepper.tsx`).
/// O web mostra os seis passos lado a lado; em 360 dp isso não cabe, por
/// isso aqui é uma barra segmentada + o rótulo do passo atual. Cancelado
/// (ou um estado desconhecido) mostra só o badge.
class RequestStatusStepper extends StatelessWidget {
  const RequestStatusStepper({required this.status, super.key});

  final RequestStatus status;

  static const _steps = [
    RequestStatus.draft,
    RequestStatus.published,
    RequestStatus.inNegotiation,
    RequestStatus.confirmed,
    RequestStatus.inProgress,
    RequestStatus.completed,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final index = _steps.indexOf(status);
    final badge = StatusBadge.request(l10n, status);
    if (index < 0) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: status == RequestStatus.cancelled
            ? StatusBadge(
                label: l10n.requestCancelledNotice,
                tone: AppTone.warning,
              )
            : badge,
      );
    }

    final step = index + 1;
    return Semantics(
      label: l10n.requestStepperSemantics(badge.label, step, _steps.length),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Container(
                    height: AppSizes.stepperBar,
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: i <= index ? colors.accent : colors.surface2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              badge,
              Text(
                l10n.requestStepperProgress(step, _steps.length),
                style: text.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
