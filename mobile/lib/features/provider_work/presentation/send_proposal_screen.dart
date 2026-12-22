import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/money_text.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../domain/meticais.dart';
import 'provider_gate.dart';
import 'provider_work_paths.dart';
import 'provider_work_providers.dart';
import 'send_proposal_controller.dart';

/// "Enviar orçamento" em dois passos: formulário e pré-visualização de como o
/// cliente vai ver a proposta. O envio só acontece no segundo passo.
class SendProposalScreen extends ConsumerStatefulWidget {
  const SendProposalScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<SendProposalScreen> createState() => _SendProposalScreenState();
}

class _SendProposalScreenState extends ConsumerState<SendProposalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _leadTime = TextEditingController();
  DateTime? _validUntilDay;
  bool _previewing = false;

  @override
  void dispose() {
    _price.dispose();
    _description.dispose();
    _leadTime.dispose();
    super.dispose();
  }

  /// O que sai para o servidor: preço em cêntimos inteiros (MZN), validade em
  /// UTC (o fim do dia escolhido, em Maputo).
  CreateProposal _body() {
    final lead = int.tryParse(_leadTime.text.trim());
    final day = _validUntilDay;
    return CreateProposal(
      price: Money(
        amountCents: parseMeticaisToCents(_price.text)!,
        currency: kMarketCurrency,
      ),
      description: _description.text.trim(),
      leadTimeDays: lead,
      validUntil: day == null ? null : endOfDayMaputoUtc(day),
    );
  }

  void _preview() {
    if (_formKey.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
      setState(() => _previewing = true);
    }
  }

  Future<void> _pickDay() async {
    final nowInMaputo = DateTime.now().toUtc().add(kMarketUtcOffset);
    final today = DateTime(
      nowInMaputo.year,
      nowInMaputo.month,
      nowInMaputo.day,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: _validUntilDay ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _validUntilDay = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(sendProposalProvider(widget.requestId));
    ref.listen(sendProposalProvider(widget.requestId), (_, next) {
      if (next is SendDone) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.provider_work_send_sent)));
        context.go(providerProposalsPath);
      }
    });

    final gated = state is SendFailed && isProviderGated(state.error);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _previewing && !gated
              ? l10n.provider_work_send_preview_title
              : l10n.provider_work_send_title,
        ),
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child:
                gated
                    ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [ProviderGateState(error: state.error)],
                    )
                    : _previewing
                    ? _PreviewStep(
                      body: _body(),
                      state: state,
                      onEdit: () => setState(() => _previewing = false),
                      onSend:
                          () => ref
                              .read(
                                sendProposalProvider(widget.requestId).notifier,
                              )
                              .send(_body()),
                    )
                    : _FormStep(
                      requestId: widget.requestId,
                      formKey: _formKey,
                      price: _price,
                      description: _description,
                      leadTime: _leadTime,
                      validUntilDay: _validUntilDay,
                      onPickDay: _pickDay,
                      onClearDay: () => setState(() => _validUntilDay = null),
                      onPreview: _preview,
                    ),
          ),
        ],
      ),
    );
  }
}

class _FormStep extends ConsumerWidget {
  const _FormStep({
    required this.requestId,
    required this.formKey,
    required this.price,
    required this.description,
    required this.leadTime,
    required this.validUntilDay,
    required this.onPickDay,
    required this.onClearDay,
    required this.onPreview,
  });

  final String requestId;
  final GlobalKey<FormState> formKey;
  final TextEditingController price;
  final TextEditingController description;
  final TextEditingController leadTime;
  final DateTime? validUntilDay;
  final VoidCallback onPickDay;
  final VoidCallback onClearDay;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final title =
        ref.watch(providerRequestProvider(requestId)).valueOrNull?.title;
    final day = validUntilDay;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Text(
                      l10n.provider_work_send_request_label(title),
                      style: text.bodyMedium?.copyWith(color: colors.muted),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  AppTextField(
                    fieldKey: const Key('proposalPrice'),
                    controller: price,
                    label: l10n.provider_work_send_price_label,
                    hint: l10n.provider_work_send_price_hint,
                    required: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    validator:
                        (value) =>
                            parseMeticaisToCents(value ?? '') == null
                                ? l10n.provider_work_send_price_invalid
                                : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    fieldKey: const Key('proposalDescription'),
                    controller: description,
                    label: l10n.provider_work_send_description_label,
                    required: true,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 2000,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    validator:
                        (value) =>
                            (value ?? '').trim().isEmpty
                                ? l10n.provider_work_send_description_required
                                : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    fieldKey: const Key('proposalLeadTime'),
                    controller: leadTime,
                    label: l10n.provider_work_send_lead_time_label,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      final v = (value ?? '').trim();
                      return v.isEmpty || int.tryParse(v) != null
                          ? null
                          : l10n.provider_work_send_lead_time_invalid;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _ValidUntilField(
                    day: day,
                    onPick: onPickDay,
                    onClear: onClearDay,
                  ),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppButton(
              key: const Key('previewProposal'),
              label: l10n.provider_work_send_preview_action,
              icon: Icons.visibility_outlined,
              expand: true,
              onPressed: onPreview,
            ),
          ),
        ),
      ],
    );
  }
}

String _formatDay(DateTime day) => DateFormat.yMd(kMarketLocale).format(day);

class _ValidUntilField extends StatelessWidget {
  const _ValidUntilField({
    required this.day,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? day;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final current = day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.provider_work_send_valid_until_label,
          style: text.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('proposalValidUntil'),
                onPressed: onPick,
                icon: const Icon(Icons.event_outlined, size: AppSizes.iconSm),
                label: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    current == null
                        ? l10n.provider_work_send_valid_until_none
                        : _formatDay(current),
                    style: text.bodyLarge?.copyWith(
                      color: current == null ? colors.muted : colors.foreground,
                    ),
                  ),
                ),
              ),
            ),
            if (current != null)
              IconButton(
                tooltip: l10n.provider_work_send_valid_until_clear,
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
      ],
    );
  }
}

class _PreviewStep extends ConsumerWidget {
  const _PreviewStep({
    required this.body,
    required this.state,
    required this.onEdit,
    required this.onSend,
  });

  final CreateProposal body;
  final SendProposalState state;
  final VoidCallback onEdit;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProviderProfileProvider).valueOrNull;
    final sending = state is SendSubmitting;
    final failure = state is SendFailed ? (state as SendFailed).error : null;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              ProposalPreviewCard(body: body, profile: profile),
              if (failure != null) ...[
                const SizedBox(height: AppSpacing.lg),
                InlineNotice(
                  message: problemMessage(l10n, mapProblem(failure)),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton(
                  key: const Key('sendProposal'),
                  label: l10n.provider_work_send_submit,
                  icon: Icons.send_rounded,
                  expand: true,
                  loading: sending,
                  onPressed: onSend,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  key: const Key('editProposal'),
                  label: l10n.provider_work_send_edit,
                  variant: AppButtonVariant.ghost,
                  expand: true,
                  onPressed: sending ? null : onEdit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Como o cliente vai ver o orçamento: nome e avaliação reais do prestador
/// (quando o perfil já chegou), preço, prazo, descrição e validade.
class ProposalPreviewCard extends StatelessWidget {
  const ProposalPreviewCard({required this.body, this.profile, super.key});

  final CreateProposal body;
  final ProviderProfile? profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final lead = body.leadTimeDays;
    final until = body.validUntil;
    final profile = this.profile;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profile?.displayName ??
                l10n.provider_work_send_preview_provider_fallback,
            style: text.titleMedium,
          ),
          if (profile != null) ...[
            const SizedBox(height: AppSpacing.xs),
            RatingStars(value: profile.ratingAvg, count: profile.ratingCount),
          ],
          const SizedBox(height: AppSpacing.md),
          MoneyText(body.price, large: true),
          if (lead != null)
            Text(
              l10n.proposalLeadTimeLabel(lead),
              style: text.bodyMedium?.copyWith(color: colors.muted),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(body.description, style: text.bodyMedium),
          if (until != null) ...[
            const SizedBox(height: AppSpacing.md),
            EyebrowText(
              l10n.provider_work_send_preview_valid_until(
                _formatDay(until.toUtc().add(kMarketUtcOffset)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
