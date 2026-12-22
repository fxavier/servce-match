import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'segmented_choice.dart';

/// Os três passos de "Como funciona" (`HowItWorksSection.tsx`), para cliente
/// ou para prestador.
class HowItWorks extends StatefulWidget {
  const HowItWorks({super.key});

  @override
  State<HowItWorks> createState() => _HowItWorksState();
}

class _HowItWorksState extends State<HowItWorks> {
  bool _provider = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final steps =
        _provider
            ? [
              (l10n.info_providerStep1Title, l10n.info_providerStep1Text),
              (l10n.info_providerStep2Title, l10n.info_providerStep2Text),
              (l10n.info_providerStep3Title, l10n.info_providerStep3Text),
            ]
            : [
              (l10n.info_customerStep1Title, l10n.info_customerStep1Text),
              (l10n.info_customerStep2Title, l10n.info_customerStep2Text),
              (l10n.info_customerStep3Title, l10n.info_customerStep3Text),
            ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedChoice<bool>(
          options: const [false, true],
          selected: _provider,
          labelOf:
              (p) => p ? l10n.info_personaProvider : l10n.info_personaCustomer,
          optionKeyOf: (p) => Key(p ? 'personaProvider' : 'personaCustomer'),
          onChanged: (p) => setState(() => _provider = p),
        ),
        for (final (i, (title, description)) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}',
                  style: text.headlineSmall?.copyWith(
                    color: colors.toneText(AppTone.accent),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        description,
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
