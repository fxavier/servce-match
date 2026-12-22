import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Entrada de avaliação 1–5 estrelas (`RatingStars` interativo do web).
/// Cada estrela é um botão de 48 dp com o seu próprio nome acessível
/// ("3 estrelas") e estado selecionado; [value] 0 = ainda sem escolha.
class RatingInput extends StatelessWidget {
  const RatingInput({required this.value, required this.onChanged, super.key});

  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          Semantics(
            button: true,
            selected: star == value,
            label: l10n.customer_flow_review_star(star),
            excludeSemantics: true,
            child: InkResponse(
              key: Key('star_$star'),
              onTap: onChanged == null ? null : () => onChanged!(star),
              radius: AppSizes.touchTarget / 2,
              child: SizedBox.square(
                dimension: AppSizes.touchTarget,
                child: Icon(
                  star <= value
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: AppSizes.iconLg,
                  color: star <= value ? colors.accent : colors.muted,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
