import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_tokens.dart';

import 'widget_helpers/pump_app.dart';
import 'widget_helpers/screen_fixtures.dart';

/// Texto pequeno e fino em que a guia do Flutter falha consoante a plataforma:
/// ela estima a cor pelos píxeis e, no Linux da CI, apanha os do esbatimento
/// das letras. Em troca verifica-se a cor exata: `muted` sobre o fundo, par que
/// `contrast_test.dart` valida em AA.
const _smallCaptions = {
  'Quero publicar pedidos e receber propostas.',
  'Pelo menos 10 caracteres, com maiúscula, minúscula, número e caráter '
      'especial.',
};

/// WCAG 1.4.3 isenta logótipos: o *wordmark* "ServiMatch" (laranja da marca
/// no tema claro) não conta para o contraste. Todo o resto conta.
class _ContrastExceptLogotype extends MinimumTextContrastGuideline {
  const _ContrastExceptLogotype();

  @override
  bool shouldSkipNode(SemanticsData data) =>
      super.shouldSkipNode(data) ||
      data.label == 'ServiMatch' ||
      _smallCaptions.contains(data.label);
}

/// Guias de acessibilidade do Flutter em todos os ecrãs principais, nos dois
/// temas: alvos de toque (48dp Android / 44pt iOS), alvos com rótulo e
/// contraste de texto (AA).
void main() {
  for (final screen in mainScreens) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('${screen.name} (${mode.name}) cumpre as guias de a11y', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpApp(
          tester,
          screen.build(),
          overrides: screen.overrides,
          themeMode: mode,
        );
        // Tempo fixo, não pumpAndSettle: o splash tem um indicador infinito.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(
          tester,
          meetsGuideline(const _ContrastExceptLogotype()),
        );
        for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
          if (_smallCaptions.contains(text.text.toPlainText())) {
            final muted =
                mode == ThemeMode.light
                    ? AppColors.light.muted
                    : AppColors.dark.muted;
            expect(text.text.style?.color, muted);
          }
        }
        semantics.dispose();
      });
    }
  }
}
