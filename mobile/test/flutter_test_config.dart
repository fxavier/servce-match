import 'dart:async';

import 'test_fonts.dart';

/// Corre antes de cada ficheiro de teste em `test/`: carrega as fontes
/// reais da app, para a medição de texto (overflow, texto grande) ser a
/// de produção e não a da fonte Ahem dos testes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
