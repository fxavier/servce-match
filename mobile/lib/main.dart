import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/app.dart';
import 'core/locale/market_locale.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting(kMarketLocale);
  Intl.defaultLocale = kMarketLocale;
  runApp(const ProviderScope(child: ServiMatchApp()));
}
