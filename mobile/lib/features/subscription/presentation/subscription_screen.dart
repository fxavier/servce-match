import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../domain/subscription_rules.dart';
import '../subscription_paths.dart';
import 'checkout_controller.dart';
import 'checkout_status.dart';
import 'non_renewal_controller.dart';
import 'payer_form_sheet.dart';
import 'subscription_labels.dart';
import 'subscription_providers.dart';

/// Página de subscrição no web: a mudança de plano ainda só existe lá.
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
                            label: l10n.subscription_see_plans,
                            icon: Icons.arrow_forward_rounded,
                            onPressed:
                                () => context.push(subscriptionPlansPath),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.center,
                          child: AppButton(
                            label: l10n.subscriptionSeePlans,
                            icon: Icons.open_in_new_rounded,
                            variant: AppButtonVariant.ghost,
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
                        : () => _changePayer(context, replacing: payer != null),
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
            child: CheckoutStatusView(
              state: checkout,
              onChangePayer:
                  () => _changePayer(context, replacing: payer != null),
            ),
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
        if (canManageRenewal(sub)) ...[
          const SizedBox(height: AppSpacing.lg),
          _RenewalSection(sub: sub),
        ],
        if (sub.status == SubscriptionStatus.cancelled) ...[
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            key: const Key('subscriptionPlansButton'),
            label: l10n.subscription_see_plans,
            icon: Icons.arrow_forward_rounded,
            expand: true,
            onPressed: () => context.push(subscriptionPlansPath),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.subscription_change_plan_on_web, style: muted),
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

  Future<void> _changePayer(
    BuildContext context, {
    required bool replacing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final saved = await PayerFormSheet.show(context, replacing: replacing);
    if (saved && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.payerSaved)));
    }
  }
}

/// Não renovação (ADR-0015): reflete o `cancelAtPeriodEnd` do servidor. Não é
/// cancelamento: o acesso mantém-se até ao fim do período.
class _RenewalSection extends ConsumerWidget {
  const _RenewalSection({required this.sub});

  final Subscription sub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(nonRenewalControllerProvider);
    final end = sub.currentPeriodEnd;
    final declared = sub.cancelAtPeriodEnd ?? false;

    Future<void> run(Future<bool> Function() action, String doneMessage) async {
      final ok = await action();
      if (!context.mounted) return;
      final error = ref.read(nonRenewalControllerProvider).error;
      // `false` sem erro = pedido ignorado (já em curso): nada a anunciar.
      if (!ok && error == null) return;
      final message =
          ok ? doneMessage : problemMessage(l10n, mapProblem(error!));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    Future<void> declare() async {
      final confirmed = await ConfirmSheet.show(
        context,
        title: l10n.subscription_non_renewal_confirm_title,
        message:
            end == null
                ? l10n.subscription_non_renewal_confirm_message_no_date
                : l10n.subscription_non_renewal_confirm_message(
                  formatDateTime(end),
                ),
        confirmLabel: l10n.subscription_non_renewal_cta,
      );
      if (!confirmed || !context.mounted) return;
      await run(
        ref.read(nonRenewalControllerProvider.notifier).declare,
        l10n.subscription_non_renewal_declared,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (declared) ...[
          InlineNotice(
            key: const Key('nonRenewalActive'),
            tone: AppTone.neutral,
            icon: Icons.event_busy_outlined,
            message:
                end == null
                    ? l10n.subscription_non_renewal_active_no_date
                    : l10n.subscription_non_renewal_active(formatDateTime(end)),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton(
          key: Key(declared ? 'resumeRenewalButton' : 'nonRenewalButton'),
          label:
              declared
                  ? l10n.subscription_resume_renewal_cta
                  : l10n.subscription_non_renewal_cta,
          variant: AppButtonVariant.outline,
          expand: true,
          loading: progress.isLoading,
          onPressed:
              declared
                  ? () => run(
                    ref.read(nonRenewalControllerProvider.notifier).withdraw,
                    l10n.subscription_renewal_resumed,
                  )
                  : declare,
        ),
      ],
    );
  }
}
