import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_text_field.dart';

/// Campo de password com botão para a mostrar (no lugar de a escrever duas
/// vezes). Sem sugestões nem correção do teclado, mesmo quando visível.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.fieldKey,
    required this.controller,
    required this.autofillHint,
    required this.enabled,
    required this.validator,
    required this.onSubmitted,
    this.helper,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String autofillHint;
  final bool enabled;
  final FormFieldValidator<String> validator;
  final VoidCallback onSubmitted;
  final String? helper;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppTextField(
      fieldKey: widget.fieldKey,
      label: l10n.registerPassword,
      controller: widget.controller,
      helper: widget.helper,
      required: true,
      enabled: widget.enabled,
      autocorrect: false,
      obscureText: !_visible,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autofillHints: [widget.autofillHint],
      onFieldSubmitted: (_) => widget.onSubmitted(),
      validator: widget.validator,
      suffixIcon: IconButton(
        key: const Key('passwordToggle'),
        tooltip:
            _visible ? l10n.registerPasswordHide : l10n.registerPasswordShow,
        icon: Icon(
          _visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
        onPressed: () => setState(() => _visible = !_visible),
      ),
    );
  }
}
