import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary, outline, ghost }

/// Botão do design system (`Button.tsx`): pílula, `primary` em gradiente
/// laranja com texto navy (AA — ver `AppColors`), `secondary` em
/// `surface-2`, `outline` e `ghost`. `loading` desativa e mostra um
/// indicador sem mudar a largura do rótulo.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// Ocupa a largura disponível (CTAs fixos em baixo).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null && !loading;
    final action = enabled ? onPressed : null;
    final minSize = Size(
      expand ? double.infinity : AppSizes.touchTarget,
      AppSizes.buttonHeight,
    );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox.square(
            dimension: AppSizes.spinner,
            child: CircularProgressIndicator(
              strokeWidth: AppSizes.spinnerStroke,
            ),
          )
        else if (icon != null)
          Icon(icon, size: AppSizes.iconSm),
        if (loading || icon != null) const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          backgroundColor: AppPalette.transparent,
          disabledBackgroundColor: AppPalette.transparent,
          foregroundColor: colors.onAccent,
          disabledForegroundColor: colors.onAccent,
          shadowColor: AppPalette.transparent,
        ),
        child: _SpinnerColor(color: colors.onAccent, child: content),
      ),
      AppButtonVariant.secondary => FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          backgroundColor: colors.surface2,
          foregroundColor: colors.foreground,
          side: BorderSide(color: colors.line),
        ),
        child: _SpinnerColor(color: colors.foreground, child: content),
      ),
      AppButtonVariant.outline => OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(minimumSize: minSize),
        child: _SpinnerColor(color: colors.foreground, child: content),
      ),
      AppButtonVariant.ghost => TextButton(
        onPressed: action,
        style: TextButton.styleFrom(minimumSize: minSize),
        child: _SpinnerColor(color: colors.foreground, child: content),
      ),
    };

    if (variant != AppButtonVariant.primary) {
      return Opacity(opacity: enabled || loading ? 1 : 0.5, child: button);
    }

    // Gradiente por baixo de um FilledButton transparente: mantém ripple,
    // foco, semântica e alvo de toque do Material.
    return Opacity(
      opacity: enabled || loading ? 1 : 0.5,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          gradient: colors.accentGradient,
          shadows: [
            BoxShadow(
              color: colors.accent.withValues(alpha: colors.isDark ? 0.35 : 0.25),
              blurRadius: AppSpacing.xxl,
              spreadRadius: -AppSpacing.md,
            ),
          ],
        ),
        child: button,
      ),
    );
  }
}

/// O `CircularProgressIndicator` usa a cor do tema; dentro do botão tem de
/// seguir a cor do texto.
class _SpinnerColor extends StatelessWidget {
  const _SpinnerColor({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => ProgressIndicatorTheme(
    data: ProgressIndicatorThemeData(color: color),
    child: child,
  );
}
