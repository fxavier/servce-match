import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../domain/subscription_rules.dart';
import 'checkout_controller.dart';
import 'payer_form_sheet.dart';
import 'subscription_labels.dart';
import 'subscription_providers.dart';

/// Página de subscrição no web: planos, mudança de plano e não renovação
/// ainda não existem na app (lacunas) e abrem-se lá.
const _webSubscriptionPath = '/pro/subscricao';

Future<void> _openWebSubscription(WidgetRef ref) => launchUrl(
  Uri.parse(
    '${ref.read(appEnvironmentProvider).webBaseUrl}$_webSubscriptionPath',
  ),
  mode: LaunchMode.externalApplication,
);

/// Estado da subscrição do prestador, pagador e "pagar agora" por push USSD.
class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subscription = ref.watch(mySubscriptionProvider);
    // Mantém vivo o estado do pagamento mesmo se a consulta da subscrição
    // falhar e o corpo do ecrã for substituído pelo estado de erro.
    ref.watch(checkoutControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscriptionTitle)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(mySubscriptionProvider);
                await ref.read(mySubscriptionProvider.future);
              },
              child: AsyncValueView<Subscription?>(
                value: subscription,
                onRetry: () => ref.invalidate(mySubscriptionProvider),
                isEmpty: (s) => s == null,
                emptyBuilder:
                    (context) => ListView(
                      // ListView para o pull-to-refresh funcionar vazio.
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: l10n.subscriptionNoneTitle,
                          description: l10n.subscriptionNoneMessage,
                          action: AppButton(
                            key: const Key('subscriptionPlansButton'),
                            label: l10n.subscriptionSeePlans,
                            icon: Icons.open_in_new_rounded,
                            variant: AppButtonVariant.outline,
                            onPressed: () => _openWebSubscription(ref),
                          ),
                        ),
                      ],
                    ),
                dataBuilder: (context, s) => _SubscriptionBody(sub: s!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionBody extends ConsumerWidget {
  const _SubscriptionBody({required this.sub});

  final Subscription sub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final muted = text.bodyMedium?.copyWith(color: colors.muted);
    final now = ref.watch(checkoutClockProvider)();
    final checkout = ref.watch(checkoutControllerProvider);
    final busy = checkout is CheckoutSubmitting || checkout is CheckoutWaiting;
    final payer = sub.payer;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Wrap: com texto grande o badge desce em vez de transbordar.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  EyebrowText(l10n.subscriptionPlanEyebrow),
                  KeyedSubtree(
                    key: const Key('subscriptionStatus'),
                    child: StatusBadge.subscription(l10n, sub.status),
                  ),
                ],
              ),
              if (sub.agreedPrice != null) ...[
                const SizedBox(height: AppSpacing.md),
                MoneyText(sub.agreedPrice!, large: true),
                Text(l10n.subscriptionPriceMonthly, style: muted),
              ],
              if (sub.currentPeriodEnd != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.subscriptionPeriodEnd(
                    formatDateTime(sub.currentPeriodEnd!),
                  ),
                  style: muted,
                ),
              ],
            ],
          ),
        ),
        if (isInGrace(sub, now)) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(
            key: const Key('graceActive'),
            icon: Icons.schedule_rounded,
            message: l10n.subscriptionGraceActive(
              formatDateTime(sub.graceEndsAt!),
            ),
          ),
        ] else if (graceHasEnded(sub, now)) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(
            key: const Key('graceEnded'),
            tone: AppTone.accent,
            icon: Icons.error_outline_rounded,
            message: l10n.subscriptionGraceEnded,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EyebrowText(l10n.subscriptionPayerLabel),
              const SizedBox(height: AppSpacing.sm),
              Text(
                payer == null
                    ? l10n.subscriptionPayerNone
                    : '${payer.maskedMsisdn} · ${walletLabel(l10n, payer.wallet)}',
                key: const Key('subscriptionPayer'),
                style: text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                key: const Key('changePayerButton'),
                icon: Icons.phone_android_rounded,
                variant: AppButtonVariant.outline,
                label: payer == null ? l10n.payerSetCta : l10n.payerChangeCta,
                onPressed:
                    busy
                        ? null
                        : () async {
                          final saved = await PayerFormSheet.show(
                            context,
                            replacing: payer != null,
                          );
                          if (saved && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.payerSaved)),
                            );
                          }
                        },
              ),
            ],
          ),
        ),
        if (payer == null &&
            (sub.status == SubscriptionStatus.pending ||
                sub.status == SubscriptionStatus.pastDue)) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(
            tone: AppTone.signal,
            icon: Icons.info_outline_rounded,
            message: l10n.checkoutNeedsPayer,
          ),
        ],
        if (checkout is! CheckoutIdle) ...[
          const SizedBox(height: AppSpacing.md),
          KeyedSubtree(
            key: const Key('checkoutStatus'),
            child: _CheckoutStatus(state: checkout),
          ),
        ],
        if (canPayNow(sub)) ...[
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            key: const Key('payNowButton'),
            icon: Icons.payments_outlined,
            label: l10n.checkoutPayNowCta,
            expand: true,
            loading: checkout is CheckoutSubmitting,
            onPressed:
                busy
                    ? null
                    : () => ref.read(checkoutControllerProvider.notifier).pay(),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.subscriptionManageOnWeb, style: muted),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.subscriptionOpenWeb,
            icon: Icons.open_in_new_rounded,
            variant: AppButtonVariant.ghost,
            onPressed: () => _openWebSubscription(ref),
          ),
        ),
      ],
    );
  }
}

class _CheckoutStatus extends ConsumerWidget {
  const _CheckoutStatus({required this.state});

  final CheckoutState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(checkoutClockProvider)();
    final checkout = ref.read(checkoutControllerProvider.notifier);

    Widget retry() => Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppButton(
        key: const Key('checkoutRetryButton'),
        label: l10n.checkoutRetryCta,
        variant: AppButtonVariant.outline,
        onPressed: checkout.reset,
      ),
    );

    return switch (state) {
      CheckoutIdle() => const SizedBox.shrink(),
      CheckoutSubmitting() => InlineNotice(
        tone: AppTone.signal,
        message: l10n.checkoutSending,
        child: const LinearProgressIndicator(),
      ),
      CheckoutWaiting(:final attempt, :final deadline) => InlineNotice(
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
        child: retry(),
      ),
      CheckoutPayerRejected() => InlineNotice(
        icon: Icons.block_rounded,
        message: l10n.checkoutRejectedMessage,
        child: retry(),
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
      CheckoutFailed(:final error) => InlineNotice(
        key: const Key('checkoutFailed'),
        icon:
            error is OfflineException
                ? Icons.wifi_off_rounded
                : Icons.error_outline_rounded,
        message:
            error is OfflineException
                ? l10n.commonOfflineMessage
                : l10n.commonGenericErrorMessage,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: const Key('checkoutResendButton'),
            label: l10n.commonRetry,
            // Mesma tentativa: reutiliza a Idempotency-Key.
            onPressed: checkout.pay,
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
