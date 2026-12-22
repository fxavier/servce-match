import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../domain/subscription_rules.dart';
import 'payer_controller.dart';
import 'subscription_labels.dart';

/// Formulário do número pagador (`PUT /v1/subscriptions/me/payer`) numa
/// *bottom sheet*. O número digitado vive só no controlador do campo; nunca
/// é registado em logs. Devolve `true` se o pagador foi guardado.
class PayerFormSheet extends ConsumerStatefulWidget {
  const PayerFormSheet({
    required this.replacing,
    this.collect = false,
    this.title,
    this.hint,
    this.saveLabel,
    super.key,
  });

  /// Já há pagador: pede confirmação antes de o substituir.
  final bool replacing;

  /// Só recolhe o pagador e devolve-o (`PayerAccount`) em vez de o gravar:
  /// usado ao subscrever, onde o número segue no `POST /v1/subscriptions`.
  final bool collect;
  final String? title;
  final String? hint;
  final String? saveLabel;

  /// Recolhe o número e a carteira para subscrever. O número completo só
  /// existe no valor devolvido (em memória), nunca é registado.
  static Future<PayerAccount?> collectPayer(
    BuildContext context, {
    required String title,
    required String hint,
    required String saveLabel,
  }) => showModalBottomSheet<PayerAccount>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (_) => PayerFormSheet(
          replacing: false,
          collect: true,
          title: title,
          hint: hint,
          saveLabel: saveLabel,
        ),
  );

  static Future<bool> show(
    BuildContext context, {
    required bool replacing,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PayerFormSheet(replacing: replacing),
    );
    return saved ?? false;
  }

  @override
  ConsumerState<PayerFormSheet> createState() => _PayerFormSheetState();
}

class _PayerFormSheetState extends ConsumerState<PayerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _msisdn = TextEditingController();
  PaymentWallet _wallet = PaymentWallet.mpesa;

  static const _wallets = [
    PaymentWallet.mpesa,
    PaymentWallet.emola,
    PaymentWallet.mkesh,
  ];

  @override
  void dispose() {
    _msisdn.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final msisdn = normalizeMsisdn(_msisdn.text)!;
    if (widget.collect) {
      Navigator.of(
        context,
      ).pop(PayerAccount(payerMsisdn: msisdn, wallet: _wallet));
      return;
    }
    if (widget.replacing) {
      final confirmed = await ConfirmSheet.show(
        context,
        title: l10n.payerConfirmTitle,
        message: l10n.payerConfirmMessage(msisdn, walletLabel(l10n, _wallet)),
        confirmLabel: l10n.payerChangeCta,
      );
      if (!confirmed || !mounted) return;
    }
    final ok = await ref
        .read(payerControllerProvider.notifier)
        .save(PayerAccount(payerMsisdn: msisdn, wallet: _wallet));
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final saving = ref.watch(payerControllerProvider);
    final error = saving.hasError ? unwrapAppException(saving.error!) : null;
    final errorText = switch (error) {
      null => null,
      OfflineException() => l10n.commonOfflineMessage,
      ServerProblemException(:final problem) when problem.status == 409 =>
        l10n.payerConflictMessage,
      _ => l10n.commonGenericErrorMessage,
    };

    return SingleChildScrollView(
      // Sobe com o teclado.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.title ?? l10n.payerFormTitle, style: text.titleLarge),
            if (widget.hint != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                widget.hint!,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.of(context).muted,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              fieldKey: const Key('payerMsisdnField'),
              label: l10n.payerFormMsisdnLabel,
              controller: _msisdn,
              hint: l10n.payerFormMsisdnHint,
              prefixText: '+258',
              required: true,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              onFieldSubmitted: (_) => _submit(),
              validator:
                  (v) =>
                      normalizeMsisdn(v ?? '') == null
                          ? l10n.payerFormMsisdnInvalid
                          : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.payerFormWalletLabel, style: text.labelMedium),
            const SizedBox(height: AppSpacing.sm),
            SegmentedChoice<PaymentWallet>(
              options: _wallets,
              selected: _wallet,
              labelOf: (w) => walletLabel(l10n, w),
              optionKeyOf: (w) => Key('wallet_${w.name}'),
              onChanged: (w) => setState(() => _wallet = w),
            ),
            if (errorText != null) ...[
              const SizedBox(height: AppSpacing.lg),
              InlineNotice(
                key: const Key('payerError'),
                message: errorText,
                icon: Icons.error_outline_rounded,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              key: const Key('payerSaveButton'),
              label: widget.saveLabel ?? l10n.payerFormSave,
              expand: true,
              loading: saving.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.commonCancel,
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed:
                  saving.isLoading
                      ? null
                      : () =>
                          widget.collect
                              ? Navigator.of(context).pop()
                              : Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
