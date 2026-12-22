import 'dart:async';

import '../test/test_fonts.dart';

/// Goldens com as fontes reais (sem isto o texto sai em Ahem).
///
/// Ficam fora de `test/` de propósito: a CI corre `flutter test` em
/// Ubuntu e a rasterização de texto difere da de macOS, onde os PNG foram
/// gerados. Correr com `flutter test test_goldens` (atualizar com
/// `--update-goldens`) sempre na mesma plataforma.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
