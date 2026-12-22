import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regista no motor de testes as fontes empacotadas (`pubspec.yaml`) e os
/// ícones Material. Sem isto os goldens saem na fonte Ahem (blocos).
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const families = {
    'Archivo': [
      'assets/fonts/Archivo-SemiBold.ttf',
      'assets/fonts/Archivo-Bold.ttf',
      'assets/fonts/Archivo-ExtraBold.ttf',
    ],
    'InstrumentSans': [
      'assets/fonts/InstrumentSans-Regular.ttf',
      'assets/fonts/InstrumentSans-Medium.ttf',
      'assets/fonts/InstrumentSans-SemiBold.ttf',
    ],
    'IBMPlexMono': [
      'assets/fonts/IBMPlexMono-Regular.ttf',
      'assets/fonts/IBMPlexMono-Medium.ttf',
    ],
    'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  }
}
