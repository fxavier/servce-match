import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'searchable_picker_sheet.dart';

/// Campo de escolha com o aspeto de `AppTextField`, que abre um
/// `SearchablePickerSheet`. É um `FormField`, por isso valida com o resto
/// do formulário e mostra o erro por baixo.
class PickerField<T> extends StatelessWidget {
  const PickerField({
    required this.label,
    required this.items,
    required this.labelOf,
    required this.value,
    required this.onChanged,
    this.required = false,
    this.validator,
    this.disabledHint,
    super.key,
  });

  final String label;
  final List<T> items;
  final String Function(T item) labelOf;
  final T? value;
  final ValueChanged<T> onChanged;
  final bool required;
  final FormFieldValidator<T>? validator;

  /// Mostrado quando não há opções (ex. distrito antes da província).
  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final enabled = items.isNotEmpty;

    return FormField<T>(
      // Reconstrói o estado do campo quando o valor muda de fora (ex. limpar
      // o distrito ao mudar de província).
      key: ValueKey(value),
      initialValue: value,
      validator: validator,
      builder:
          (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Text.rich(
                  TextSpan(
                    text: label,
                    children: [
                      if (required)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: colors.toneBase(AppTone.accent),
                          ),
                        ),
                    ],
                  ),
                  style: text.labelMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                button: true,
                label: label,
                value: value == null ? null : labelOf(value as T),
                child: InkWell(
                  borderRadius: AppRadii.mdAll,
                  onTap:
                      !enabled
                          ? null
                          : () async {
                            final picked = await SearchablePickerSheet.show<T>(
                              context,
                              title: label,
                              items: items,
                              labelOf: labelOf,
                              selected: value,
                            );
                            if (picked != null) {
                              field.didChange(picked);
                              onChanged(picked);
                            }
                          },
                  child: InputDecorator(
                    isEmpty: value == null,
                    isFocused: false,
                    decoration: InputDecoration(
                      enabled: enabled,
                      hintText: enabled ? l10n.commonChoose : disabledHint,
                      errorText: field.errorText,
                      errorMaxLines: 3,
                      hintMaxLines: 2,
                      suffixIcon: Icon(
                        Icons.expand_more_rounded,
                        color: colors.muted,
                      ),
                    ),
                    child:
                        value == null
                            ? null
                            : Text(labelOf(value as T), style: text.bodyLarge),
                  ),
                ),
              ),
            ],
          ),
    );
  }
}
