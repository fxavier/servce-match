import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/app_tokens.dart';

/// WCAG 2.x: (L1 + 0.05) / (L2 + 0.05). Cores com alfa são compostas sobre
/// o fundo antes de medir — é o que o ecrã mostra.
double contrast(Color fg, Color bg) {
  final top = Color.alphaBlend(fg, bg);
  final a = top.computeLuminance();
  final b = bg.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

const _aaBody = 4.5;

void main() {
  for (final (name, c, theme) in [
    ('escuro', AppColors.dark, AppTheme.dark),
    ('claro', AppColors.light, AppTheme.light),
  ]) {
    group('contraste AA — tema $name', () {
      final scheme = theme.colorScheme;
      final pairs = <String, (Color, Color)>{
        'foreground / background': (c.foreground, c.background),
        'foreground / surface': (c.foreground, c.surface),
        'foreground / surface-2': (c.foreground, c.surface2),
        'muted / background': (c.muted, c.background),
        'muted / surface': (c.muted, c.surface),
        'muted / surface-2': (c.muted, c.surface2),
        'texto do CTA / orange-600': (c.onAccent, AppPalette.orange600),
        'texto do CTA / orange-500': (c.onAccent, AppPalette.orange500),
        'texto do CTA / orange-400': (c.onAccent, AppPalette.orange400),
        'erro de formulário / surface': (c.errorText, c.surface),
        'snackbar': (c.background, c.foreground),
        'onPrimary / primary': (scheme.onPrimary, scheme.primary),
        'onErrorContainer / errorContainer': (
          scheme.onErrorContainer,
          scheme.errorContainer,
        ),
        for (final tone in AppTone.values) ...{
          'badge ${tone.name}': (c.toneText(tone), c.toneBackground(tone)),
          'texto ${tone.name} / surface': (c.toneText(tone), c.surface),
        },
      };

      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        test(label, () {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(_aaBody),
            reason: '$label tem ${contrast(fg, bg).toStringAsFixed(2)}:1',
          );
        });
      }
    });
  }

  test('o branco do web sobre o laranja falharia AA (razão da decisão)', () {
    expect(contrast(AppPalette.white, AppPalette.orange500), lessThan(_aaBody));
  });
}
