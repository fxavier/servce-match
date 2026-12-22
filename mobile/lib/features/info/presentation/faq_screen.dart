import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Perguntas frequentes (`FaqPage.tsx`).
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final groups = [
      (
        l10n.info_faqCustomers,
        [
          (l10n.info_faqFreeQ, l10n.info_faqFreeA),
          (l10n.info_faqTrustQ, l10n.info_faqTrustA),
          (l10n.info_faqCancelQ, l10n.info_faqCancelA),
        ],
      ),
      (
        l10n.info_faqProviders,
        [
          (l10n.info_faqMatchingQ, l10n.info_faqMatchingA),
          (l10n.info_faqPlanQ, l10n.info_faqPlanA),
          (l10n.info_faqPaymentQ, l10n.info_faqPaymentA),
        ],
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.info_faqTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final (title, items) in groups) ...[
            Text(title, style: text.titleLarge),
            for (final (question, answer) in items)
              ExpansionTile(
                title: Text(question, style: text.titleMedium),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: AppSpacing.lg),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(
                    answer,
                    style: text.bodyMedium?.copyWith(color: colors.muted),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ],
      ),
    );
  }
}
