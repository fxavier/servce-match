import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Logótipo tipográfico "Servi**Match**" (Archivo 800, "Match" no acento).
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({this.compact = false, super.key});

  /// Tamanho de barra de topo.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).appTitle,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          text: 'Servi',
          children: [
            // Logótipo: isento de contraste mínimo (WCAG 1.4.3).
            TextSpan(
              text: 'Match',
              style: TextStyle(color: AppColors.of(context).accent),
            ),
          ],
        ),
        style:
            compact
                ? Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: Theme.of(context).textTheme.titleLarge?.fontSize,
                )
                : Theme.of(context).textTheme.displaySmall,
      ),
    );
  }
}

/// Ecrã de arranque com a marca: usado enquanto se verifica a versão e
/// enquanto a sessão é restaurada do secure storage.
class BrandSplash extends StatelessWidget {
  const BrandSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: AppLocalizations.of(context).commonLoading,
          excludeSemantics: true,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandWordmark(),
              SizedBox(height: AppSpacing.xl),
              SizedBox(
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
