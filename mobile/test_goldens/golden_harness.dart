import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/widget_helpers/pump_app.dart';

/// Matriz dos goldens: tema × tamanho de ecrã × escala de texto.
const goldenThemes = {'light': ThemeMode.light, 'dark': ThemeMode.dark};
const goldenSizes = [Size(360, 640), Size(412, 915)];
const goldenTextScales = [1.0, 2.0];

/// Gera um teste por combinação da matriz. Animações desligadas (como com
/// "reduzir movimento"), para o PNG ser determinístico; um overflow de
/// layout falha o teste.
void goldenMatrix(
  String name,
  Widget Function() build, {
  List<Override> overrides = const [],
  bool scrollable = true,
}) {
  for (final MapEntry(key: themeName, value: mode) in goldenThemes.entries) {
    for (final size in goldenSizes) {
      for (final scale in goldenTextScales) {
        final id =
            '${name}_${themeName}_${size.width.toInt()}x${size.height.toInt()}'
            '_text${scale.toStringAsFixed(0)}x';
        testWidgets(id, (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          await pumpApp(
            tester,
            scrollable
                ? Scaffold(
                    body: SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(width: double.infinity, child: build()),
                      ),
                    ),
                  )
                : build(),
            overrides: overrides,
            themeMode: mode,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$id.png'),
          );
        });
      }
    }
  }
}
