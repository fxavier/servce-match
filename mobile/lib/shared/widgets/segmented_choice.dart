import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Escolha única entre poucas opções curtas (`Chip.tsx`), em vez de rádios
/// ou de um *dropdown*. Quebra para a linha seguinte em ecrãs estreitos e
/// com texto grande — nunca transborda.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.optionKeyOf,
    super.key,
  });

  final List<T> options;
  final T? selected;
  final String Function(T option) labelOf;
  final ValueChanged<T>? onChanged;
  final Key Function(T option)? optionKeyOf;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in options)
          ChoiceChip(
            key: optionKeyOf?.call(option),
            label: Text(labelOf(option)),
            selected: option == selected,
            labelStyle: text.labelMedium?.copyWith(
              color: option == selected
                  ? colors.toneText(AppTone.accent)
                  : colors.foreground,
            ),
            onSelected: onChanged == null ? null : (_) => onChanged!(option),
          ),
      ],
    );
  }
}
