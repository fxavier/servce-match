import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Ecrã de arranque com a marca: usado enquanto se verifica a versão e
/// enquanto a sessão é restaurada do secure storage.
class BrandSplash extends StatelessWidget {
  const BrandSplash({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: Center(
        child: Semantics(
          label: l10n.commonLoading,
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Servi',
                  children: [
                    // Logótipo: isento de contraste mínimo (WCAG 1.4.3).
                    TextSpan(
                      text: 'Match',
                      style: TextStyle(color: colors.accent),
                    ),
                  ],
                ),
                style: text.displaySmall,
              ),
              const SizedBox(height: AppSpacing.xl),
              const SizedBox(
                width: AppSpacing.xxxl * 2,
                child: LinearProgressIndicator(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
