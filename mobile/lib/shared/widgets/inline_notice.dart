import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Aviso em linha (fundo tonal + borda + ícone) para mensagens de estado
/// que não são um ecrã de erro: sessão cancelada, período de graça,
/// pagamento em curso… Anunciado aos leitores de ecrã quando aparece.
class InlineNotice extends StatelessWidget {
  const InlineNotice({
    required this.message,
    this.tone = AppTone.warning,
    this.icon,
    this.title,
    this.child,
    super.key,
  });

  final String message;
  final AppTone tone;
  final IconData? icon;
  final String? title;

  /// Conteúdo extra por baixo da mensagem (ex. um botão).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fg = colors.toneText(tone);

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.toneBackground(tone),
          borderRadius: AppRadii.mdAll,
          border: Border.all(color: colors.toneBorder(tone)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon ?? _defaultIcon,
                size: AppSizes.iconSm,
                color: colors.toneBase(tone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(title!, style: text.titleMedium?.copyWith(color: fg)),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    Text(message, style: text.bodyMedium?.copyWith(color: fg)),
                    if (child != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      child!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData get _defaultIcon => switch (tone) {
    AppTone.success => Icons.check_circle_outline_rounded,
    AppTone.signal => Icons.info_outline_rounded,
    _ => Icons.warning_amber_rounded,
  };
}
