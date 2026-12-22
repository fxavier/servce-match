import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Vazio = ícone + explicação + ação (`EmptyState.tsx`), nunca uma lista
/// simplesmente ausente.
// ponytail: borda sólida em vez da tracejada do web — o Flutter não tem
// borda tracejada nativa; trocar por um CustomPainter se o design insistir.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.description,
    this.icon = Icons.inbox_outlined,
    this.action,
    super.key,
  });

  final String title;
  final String? description;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return StatePanel(
      borderColor: colors.line,
      background: AppPalette.transparent,
      iconBackground: colors.surface2,
      icon: Icon(icon, size: AppSizes.icon, color: colors.muted),
      title: Text(title, style: text.titleLarge, textAlign: TextAlign.center),
      description: description == null
          ? null
          : Text(
              description!,
              style: text.bodyMedium?.copyWith(color: colors.muted),
              textAlign: TextAlign.center,
            ),
      footer: action,
    );
  }
}

/// Moldura comum de `EmptyState` e `ErrorState`.
class StatePanel extends StatelessWidget {
  const StatePanel({
    required this.borderColor,
    required this.background,
    required this.iconBackground,
    required this.icon,
    required this.title,
    this.description,
    this.footer,
    super.key,
  });

  final Color borderColor;
  final Color background;
  final Color iconBackground;
  final Widget icon;
  final Widget title;
  final Widget? description;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: ExcludeSemantics(child: icon),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            title,
            if (description != null) ...[
              const SizedBox(height: AppSpacing.sm),
              description!,
            ],
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.lg),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
