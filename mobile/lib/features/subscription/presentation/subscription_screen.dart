import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../domain/subscription_rules.dart';
import 'checkout_controller.dart';
import 'payer_form_dialog.dart';
import 'subscription_labels.dart';
import 'subscription_providers.dart';

/// Estado da subscrição do prestador, pagador e "pagar agora" por push USSD.
/// Mudança de plano e não renovação ficam no web (issue #26).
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
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 96),
                          child: Column(
                            children: [
                              const Icon(Icons.receipt_long_outlined, size: 48),
                              const SizedBox(height: 12),
                              Text(l10n.subscriptionNoneTitle),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  l10n.subscriptionNoneMessage,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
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
    final now = ref.watch(checkoutClockProvider)();
    final checkout = ref.watch(checkoutControllerProvider);
    final busy = checkout is CheckoutSubmitting || checkout is CheckoutWaiting;
    final payer = sub.payer;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.subscriptionStatusLabel}: '
                  '${statusLabel(l10n, sub.status)}',
                  key: const Key('subscriptionStatus'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (sub.agreedPrice != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.subscriptionPriceLabel}: '
                    '${formatMoney(sub.agreedPrice!.amountCents, sub.agreedPrice!.currency)}',
                  ),
                ],
                if (sub.currentPeriodEnd != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.subscriptionPeriodEndLabel}: '
                    '${formatDateTime(sub.currentPeriodEnd!)}',
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  payer == null
                      ? l10n.subscriptionPayerNone
                      : '${l10n.subscriptionPayerLabel}: ${payer.maskedMsisdn} '
                          '(${walletLabel(l10n, payer.wallet)})',
                  key: const Key('subscriptionPayer'),
                ),
                if (isInGrace(sub, now)) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.subscriptionGraceActive(
                      formatDateTime(sub.graceEndsAt!),
                    ),
                    key: const Key('graceActive'),
                  ),
                ] else if (graceHasEnded(sub, now)) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.subscriptionGraceEnded,
                    key: const Key('graceEnded'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('changePayerButton'),
          icon: const Icon(Icons.phone_android),
          label: Text(payer == null ? l10n.payerSetCta : l10n.payerChangeCta),
          onPressed:
              busy
                  ? null
                  : () async {
                    final saved = await showDialog<bool>(
                      context: context,
                      builder: (_) => const PayerFormDialog(),
                    );
                    if (saved == true && context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l10n.payerSaved)));
                    }
                  },
        ),
        const SizedBox(height: 12),
        if (payer == null &&
            (sub.status == SubscriptionStatus.pending ||
                sub.status == SubscriptionStatus.pastDue))
          Text(l10n.checkoutNeedsPayer),
        if (canPayNow(sub))
          FilledButton.icon(
            key: const Key('payNowButton'),
            icon: const Icon(Icons.payments_outlined),
            label: Text(l10n.checkoutPayNowCta),
            onPressed:
                busy
                    ? null
                    : () => ref.read(checkoutControllerProvider.notifier).pay(),
          ),
        const SizedBox(height: 12),
        _CheckoutStatus(state: checkout),
        const SizedBox(height: 24),
        Text(
          l10n.subscriptionManageOnWeb,
          style: Theme.of(context).textTheme.bodySmall,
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

    Widget box(Widget child) => Card(
      key: const Key('checkoutStatus'),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
    Widget retry() => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton(
        key: const Key('checkoutRetryButton'),
        onPressed: () => ref.read(checkoutControllerProvider.notifier).reset(),
        child: Text(l10n.checkoutRetryCta),
      ),
    );

    return switch (state) {
      CheckoutIdle() => const SizedBox.shrink(),
      CheckoutSubmitting() => box(
        Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(l10n.checkoutSending)),
          ],
        ),
      ),
      CheckoutWaiting(:final attempt, :final deadline) => box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              l10n.checkoutWaitingTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.checkoutWaitingMessage(
                attempt.maskedMsisdn,
                walletLabel(l10n, attempt.wallet),
              ),
            ),
            const SizedBox(height: 4),
            Text(l10n.checkoutWaitingUntil(formatDateTime(deadline))),
          ],
        ),
      ),
      CheckoutPaid() => box(
        Text(l10n.checkoutPaidMessage, key: const Key('checkoutPaid')),
      ),
      CheckoutExpired() => box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.checkoutExpiredTitle,
              key: const Key('checkoutExpired'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(l10n.checkoutExpiredMessage),
            retry(),
          ],
        ),
      ),
      CheckoutPayerRejected() => box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(l10n.checkoutRejectedMessage), retry()],
        ),
      ),
      CheckoutOutcomeUnknown() => box(Text(l10n.checkoutUnknownMessage)),
      CheckoutRateLimited(:final retryAt) => box(
        Text(
          retryAt == null
              ? l10n.checkoutRateLimitedNoWait
              : l10n.checkoutRateLimitedMessage(
                _ceilMinutes(retryAt.difference(now)),
              ),
          key: const Key('checkoutRateLimited'),
        ),
      ),
      CheckoutNothingToPay() => box(Text(l10n.checkoutNothingToPayMessage)),
      CheckoutFailed(:final error) => box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error is OfflineException
                  ? l10n.commonOfflineMessage
                  : l10n.commonGenericErrorMessage,
              key: const Key('checkoutFailed'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('checkoutResendButton'),
              // Mesma tentativa: reutiliza a Idempotency-Key.
              onPressed:
                  () => ref.read(checkoutControllerProvider.notifier).pay(),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    };
  }

  int _ceilMinutes(Duration d) {
    final m = (d.inSeconds / 60).ceil();
    return m < 1 ? 1 : m;
  }
}
