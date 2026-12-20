import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/subscription_rules.dart';
import 'payer_controller.dart';
import 'subscription_labels.dart';

/// Formulário do número pagador (`PUT /v1/subscriptions/me/payer`). O número
/// digitado vive só no controlador do campo; nunca é registado em logs.
class PayerFormDialog extends ConsumerStatefulWidget {
  const PayerFormDialog({super.key});

  @override
  ConsumerState<PayerFormDialog> createState() => _PayerFormDialogState();
}

class _PayerFormDialogState extends ConsumerState<PayerFormDialog> {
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
    final ok = await ref
        .read(payerControllerProvider.notifier)
        .save(
          PayerAccount(
            payerMsisdn: normalizeMsisdn(_msisdn.text)!,
            wallet: _wallet,
          ),
        );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saving = ref.watch(payerControllerProvider);
    final error = saving.hasError ? unwrapAppException(saving.error!) : null;
    final errorText = switch (error) {
      null => null,
      OfflineException() => l10n.commonOfflineMessage,
      ServerProblemException(:final problem) when problem.status == 409 =>
        l10n.payerConflictMessage,
      _ => l10n.commonGenericErrorMessage,
    };

    return AlertDialog(
      title: Text(l10n.payerFormTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('payerMsisdnField'),
              controller: _msisdn,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              decoration: InputDecoration(
                labelText: l10n.payerFormMsisdnLabel,
                hintText: l10n.payerFormMsisdnHint,
                prefixText: '+258 ',
              ),
              validator:
                  (v) =>
                      normalizeMsisdn(v ?? '') == null
                          ? l10n.payerFormMsisdnInvalid
                          : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaymentWallet>(
              key: const Key('payerWalletField'),
              value: _wallet,
              decoration: InputDecoration(labelText: l10n.payerFormWalletLabel),
              items: [
                for (final w in _wallets)
                  DropdownMenuItem(value: w, child: Text(walletLabel(l10n, w))),
              ],
              onChanged: (w) => setState(() => _wallet = w ?? _wallet),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 12),
              Text(
                errorText,
                key: const Key('payerError'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              saving.isLoading ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('payerSaveButton'),
          onPressed: saving.isLoading ? null : _submit,
          child: Text(l10n.payerFormSave),
        ),
      ],
    );
  }
}
