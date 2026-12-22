import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Estrelas 1–5 só de leitura (`RatingStars.tsx`), anunciadas como
/// "4,5 de 5 estrelas".
// ponytail: modo interativo do web (nova avaliação) omitido — a app ainda
// não tem avaliações; acrescentar quando houver esse ecrã.
class RatingStars extends StatelessWidget {
  const RatingStars({required this.value, this.count, super.key});

  final double value;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final rounded = value.round();
    final valueText = value.toStringAsFixed(1).replaceAll('.', ',');

    return Semantics(
      label: l10n.ratingSemantics(valueText),
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= rounded ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: AppSizes.iconSm,
                  color: star <= rounded ? colors.accent : colors.muted,
                ),
            ],
          ),
          Text(valueText, style: text.labelMedium),
          if (count != null)
            Text('($count)', style: text.bodySmall),
        ],
      ),
    );
  }
}
