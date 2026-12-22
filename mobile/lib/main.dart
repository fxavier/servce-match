import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/locale/market_locale.dart';
import 'core/theme/theme_mode_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting(kMarketLocale);
  Intl.defaultLocale = kMarketLocale;
  _registerFontLicenses();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const ServiMatchApp(),
    ),
  );
}

/// As fontes empacotadas são OFL: a licença tem de acompanhar a app
/// (aparece no ecrã de licenças do Flutter).
void _registerFontLicenses() {
  const licenses = {
    'Archivo': 'assets/fonts/OFL-Archivo.txt',
    'Instrument Sans': 'assets/fonts/OFL-InstrumentSans.txt',
    'IBM Plex Mono': 'assets/fonts/OFL-IBMPlexMono.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: path) in licenses.entries) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(path));
    }
  });
}
