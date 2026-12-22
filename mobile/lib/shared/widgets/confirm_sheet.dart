import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_button.dart';

/// Confirmação de uma ação irreversível ou com consequências, em *bottom
/// sheet* com o resumo do que vai acontecer (o equivalente móvel do
/// `Dialog.tsx` de confirmação). Devolve `true` só se o utilizador
/// confirmar; vibra levemente ao confirmar.
abstract final class ConfirmSheet {
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    Widget? summary,
  }) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final colors = AppColors.of(context);
        final text = Theme.of(context).textTheme;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: text.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: text.bodyMedium?.copyWith(color: colors.muted),
              ),
              if (summary != null) ...[
                const SizedBox(height: AppSpacing.lg),
                summary,
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                key: const Key('confirmSheetConfirm'),
                label: confirmLabel,
                expand: true,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.of(context).pop(true);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                key: const Key('confirmSheetCancel'),
                label: l10n.commonCancel,
                variant: AppButtonVariant.ghost,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        );
      },
    );
    return confirmed ?? false;
  }
}
