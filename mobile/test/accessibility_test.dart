import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_helpers/pump_app.dart';
import 'widget_helpers/screen_fixtures.dart';

/// WCAG 1.4.3 isenta logótipos: o *wordmark* "ServiMatch" (laranja da marca
/// no tema claro) não conta para o contraste. Todo o resto conta.
class _ContrastExceptLogotype extends MinimumTextContrastGuideline {
  const _ContrastExceptLogotype();

  @override
  bool shouldSkipNode(SemanticsData data) =>
      super.shouldSkipNode(data) || data.label == 'ServiMatch';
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
        semantics.dispose();
      });
    }
  }
}
