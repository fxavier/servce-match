import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/connectivity/connectivity_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../../shared/widgets/request_status_stepper.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../../shared/widgets/status_badge.dart';

// ponytail: catálogo só de debug (rota registada apenas com kDebugMode);
// os textos de exemplo não passam pelo l10n de propósito.

/// Uma secção do catálogo. As mesmas secções alimentam os golden tests
/// (`test_goldens/`), para o catálogo e os goldens não divergirem.
typedef CatalogSection = ({String name, WidgetBuilder builder});

final List<CatalogSection> designSystemSections = [
  (name: 'buttons', builder: (_) => const _Buttons()),
  (name: 'badges', builder: (_) => const _Badges()),
  (name: 'card', builder: (_) => const _SampleCard()),
  (name: 'form', builder: (_) => const _Form()),
  (name: 'stepper', builder: (_) => const _Steppers()),
  (name: 'states', builder: (_) => const _States()),
  (name: 'skeleton', builder: (_) => const SkeletonList(count: 2)),
  (
    name: 'offline_banner',
    builder: (_) => ProviderScope(
      overrides: [isOnlineProvider.overrideWithValue(false)],
      child: const OfflineBanner(),
    ),
  ),
];

class DesignSystemScreen extends ConsumerWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design system'),
        actions: [
          IconButton(
            tooltip: 'Alternar tema',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .set(isDark ? ThemeMode.light : ThemeMode.dark),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Modo: ${mode.name}', style: Theme.of(context).textTheme.bodySmall),
          for (final section in designSystemSections) ...[
            const SizedBox(height: AppSpacing.xl),
            EyebrowText(section.name, accent: true),
            const SizedBox(height: AppSpacing.md),
            section.builder(context),
          ],
        ],
      ),
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    void noop() {}
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        AppButton(label: 'Publicar pedido', icon: Icons.add_rounded, onPressed: noop),
        const AppButton(label: 'A publicar', loading: true, onPressed: null),
        const AppButton(label: 'Indisponível', onPressed: null),
        AppButton(label: 'Seguinte', variant: AppButtonVariant.secondary, onPressed: noop),
        AppButton(label: 'Alterar pagador', variant: AppButtonVariant.outline, onPressed: noop),
        AppButton(label: 'Cancelar', variant: AppButtonVariant.ghost, onPressed: noop),
      ],
    );
  }
}

class _Badges extends StatelessWidget {
  const _Badges();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final s in RequestStatus.values) StatusBadge.request(l10n, s),
        for (final s in ProposalStatus.values) StatusBadge.proposal(l10n, s),
        for (final s in SubscriptionStatus.values)
          StatusBadge.subscription(l10n, s),
        const StatusBadge(label: 'WhatsApp', tone: AppTone.whatsapp),
      ],
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: () {},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EyebrowText('Pedido · SM-2026-0042'),
          const SizedBox(height: AppSpacing.sm),
          Text('Reparar fuga na casa de banho', style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          const RatingStars(value: 4.6, count: 38),
          const SizedBox(height: AppSpacing.md),
          const MoneyText(Money(amountCents: 120000, currency: 'MZN'), large: true),
          const SizedBox(height: AppSpacing.md),
          StatusBadge.proposal(l10n, ProposalStatus.sent),
        ],
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  UrgencyLevel _urgency = UrgencyLevel.normal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: l10n.requestFormTitleLabel,
          hint: 'Ex.: Reparar fuga na casa de banho',
          helper: l10n.requestFormValidationTitleLength,
          required: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: l10n.payerFormMsisdnLabel,
          hint: l10n.payerFormMsisdnHint,
          prefixText: '+258 ',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: AppSpacing.lg),
        SegmentedChoice<UrgencyLevel>(
          options: const [
            UrgencyLevel.low,
            UrgencyLevel.normal,
            UrgencyLevel.high,
            UrgencyLevel.urgent,
          ],
          selected: _urgency,
          labelOf: (u) => switch (u) {
            UrgencyLevel.low => l10n.urgencyLow,
            UrgencyLevel.normal => l10n.urgencyNormal,
            UrgencyLevel.high => l10n.urgencyHigh,
            _ => l10n.urgencyUrgent,
          },
          onChanged: (u) => setState(() => _urgency = u),
        ),
      ],
    );
  }
}

class _Steppers extends StatelessWidget {
  const _Steppers();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RequestStatusStepper(status: RequestStatus.published),
      SizedBox(height: AppSpacing.lg),
      RequestStatusStepper(status: RequestStatus.inNegotiation),
      SizedBox(height: AppSpacing.lg),
      RequestStatusStepper(status: RequestStatus.cancelled),
    ],
  );
}

class _States extends StatelessWidget {
  const _States();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineNotice(message: l10n.authCancelled),
        const SizedBox(height: AppSpacing.md),
        InlineNotice(
          tone: AppTone.signal,
          title: l10n.checkoutWaitingTitle,
          message: l10n.checkoutWaitingMessage('+258 84 ••• ••12', 'M-Pesa'),
        ),
        const SizedBox(height: AppSpacing.md),
        InlineNotice(tone: AppTone.success, message: l10n.checkoutPaidMessage),
        const SizedBox(height: AppSpacing.lg),
        EmptyState(
          title: 'Ainda sem propostas',
          description: l10n.proposalsEmptyMessage,
          action: AppButton(
            label: l10n.commonRetry,
            variant: AppButtonVariant.outline,
            onPressed: () {},
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ErrorState(
          error: const ServerProblemException(
            ProblemDetails(
              title: 'Não foi possível carregar',
              detail: 'O servidor não respondeu a tempo.',
              status: 503,
            ),
            correlationId: '7f3a9c2e',
          ),
          onRetry: () {},
        ),
      ],
    );
  }
}
