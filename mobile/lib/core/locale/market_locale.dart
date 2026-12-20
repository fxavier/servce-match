import 'package:intl/intl.dart';

/// Mercado único: Moçambique (ADR-0017 D10). Única fonte de locale/moeda/fuso
/// da app.
///
/// `intl` não traz dados de `pt_MZ` (`NumberFormat.localeExists('pt_MZ')` é
/// falso), por isso usa-se `pt_PT`, que dá a mesma convenção (vírgula decimal,
/// `dd/MM/yyyy`). Se o `intl` passar a ter `pt_MZ`, só esta constante muda.
const String kMarketLocale = 'pt_PT';
const String kMarketCurrency = 'MZN';

/// Símbolo CLDR de MZN em pt-MZ.
const String kMarketCurrencySymbol = 'MTn';
const String kMarketTimeZone = 'Africa/Maputo';

/// Africa/Maputo não tem DST (CAT, UTC+2): a apresentação converte UTC com
/// um desfasamento fixo.
const Duration kMarketUtcOffset = Duration(hours: 2);

/// Formata um valor em cêntimos (`amountCents`) na moeda [currency].
String formatMoney(int amountCents, String currency) => NumberFormat.currency(
  locale: kMarketLocale,
  name: currency,
  symbol: currency == kMarketCurrency ? kMarketCurrencySymbol : null,
).format(amountCents / 100);

/// Formata um instante UTC na hora de Maputo. Requer
/// `initializeDateFormatting(kMarketLocale)` prévio (feito em `main`).
String formatDateTime(DateTime utc) => DateFormat.yMd(
  kMarketLocale,
).add_Hm().format(utc.toUtc().add(kMarketUtcOffset));
