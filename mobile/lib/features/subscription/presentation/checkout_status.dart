import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/inline_notice.dart';
import 'checkout_controller.dart';
import 'subscription_labels.dart';

/// Estado do pedido de pagamento por push (pagar agora ou subscrever): envio,
/// "a aguardar confirmação no telemóvel" com o número **mascarado pelo
/// servidor**, expirado, recusado, limite, erro. Nunca mostra o número
/// completo.
class CheckoutStatusView extends ConsumerWidget {
  const CheckoutStatusView({
    required this.state,
    this.onChangePayer,
    super.key,
  });

  final CheckoutState state;

  /// Oferecido quando o pagamento foi recusado: mudar o pagador é a saída.
  final VoidCallback? onChangePayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(checkoutClockProvider)();
    final checkout = ref.read(checkoutControllerProvider.notifier);

    Widget actions(List<Widget> buttons) => Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: buttons,
    );

    return switch (state) {
      CheckoutIdle() => const SizedBox.shrink(),
      CheckoutSubmitting() => InlineNotice(
        tone: AppTone.signal,
        message: l10n.checkoutSending,
        child: const LinearProgressIndicator(),
      ),
      CheckoutWaiting(:final attempt, :final deadline) => InlineNotice(
        key: const Key('checkoutWaiting'),
        tone: AppTone.signal,
        icon: Icons.phone_iphone_rounded,
        title: l10n.checkoutWaitingTitle,
        message:
            '${l10n.checkoutWaitingMessage(attempt.maskedMsisdn, walletLabel(l10n, attempt.wallet))} '
            '${l10n.checkoutWaitingUntil(formatDateTime(deadline))}',
        child: const LinearProgressIndicator(),
      ),
      CheckoutPaid() => InlineNotice(
        key: const Key('checkoutPaid'),
        tone: AppTone.success,
        icon: Icons.check_circle_outline_rounded,
        message: l10n.checkoutPaidMessage,
      ),
      CheckoutExpired() => InlineNotice(
        key: const Key('checkoutExpired'),
        icon: Icons.timer_off_outlined,
        title: l10n.checkoutExpiredTitle,
        message: l10n.checkoutExpiredMessage,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: const Key('checkoutRetryButton'),
            label: l10n.checkoutRetryCta,
            variant: AppButtonVariant.outline,
            // Nova intenção: chave de idempotência nova.
            onPressed: checkout.requestNewPayment,
          ),
        ),
      ),
      CheckoutPayerRejected() => InlineNotice(
        key: const Key('checkoutRejected'),
        icon: Icons.block_rounded,
        message: l10n.checkoutRejectedMessage,
        child: actions([
          AppButton(
            key: const Key('checkoutRetryButton'),
            label: l10n.checkoutRetryCta,
            variant: AppButtonVariant.outline,
            onPressed: checkout.requestNewPayment,
          ),
          if (onChangePayer != null)
            AppButton(
              key: const Key('checkoutChangePayerButton'),
              label: l10n.subscription_change_payer_cta,
              variant: AppButtonVariant.ghost,
              onPressed: () {
                checkout.reset();
                onChangePayer!();
              },
            ),
        ]),
      ),
      CheckoutOutcomeUnknown() => InlineNotice(
        tone: AppTone.signal,
        icon: Icons.hourglass_empty_rounded,
        message: l10n.checkoutUnknownMessage,
      ),
      CheckoutRateLimited(:final retryAt) => InlineNotice(
        key: const Key('checkoutRateLimited'),
        icon: Icons.timer_outlined,
        message:
            retryAt == null
                ? l10n.checkoutRateLimitedNoWait
                : l10n.checkoutRateLimitedMessage(
                  _ceilMinutes(retryAt.difference(now)),
                ),
      ),
      CheckoutNothingToPay() => InlineNotice(
        tone: AppTone.neutral,
        icon: Icons.info_outline_rounded,
        message: l10n.checkoutNothingToPayMessage,
      ),
      CheckoutPushActive() => InlineNotice(
        key: const Key('checkoutPushActive'),
        tone: AppTone.signal,
        icon: Icons.phone_iphone_rounded,
        message: l10n.subscription_push_active,
      ),
      CheckoutFailed(:final error) => InlineNotice(
        key: const Key('checkoutFailed'),
        icon:
            error is OfflineException
                ? Icons.wifi_off_rounded
                : Icons.error_outline_rounded,
        message:
            error is ServerProblemException
                ? problemMessage(l10n, mapProblem(error))
                : error is OfflineException
                ? l10n.commonOfflineMessage
                : l10n.commonGenericErrorMessage,
        // Erro definitivo do servidor (4xx): não há "mesma tentativa" a
        // repetir; o utilizador recomeça pelo botão da página. Em 5xx e
        // offline a intenção mantém-se e repete-se com a mesma chave.
        child:
            _isDefinitive(error)
                ? null
                : Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    key: const Key('checkoutResendButton'),
                    label: l10n.commonRetry,
                    // Mesma intenção: reutiliza a Idempotency-Key.
                    onPressed: checkout.retry,
                  ),
                ),
      ),
    };
  }

  int _ceilMinutes(Duration d) {
    final m = (d.inSeconds / 60).ceil();
    return m < 1 ? 1 : m;
  }
}

/// 4xx (com ou sem problem+json, p. ex. um 403 HTML de um proxy): resposta
/// definitiva, sem retry.
bool _isDefinitive(Object error) {
  final status = mapProblem(error).statusCode;
  return status != null && status >= 400 && status < 500;
}
