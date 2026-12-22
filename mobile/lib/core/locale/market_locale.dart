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
///
/// O CLDR de `pt` tem `minimumGroupingDigits = 2`: não agrupa milhares com
/// 4 dígitos (`1200,00 MTn`, mas `12 345,50 MTn` — ADR-0017, igual ao web).
/// Os dados do `intl` não aplicam essa regra, por isso aplica-se aqui.
String formatMoney(int amountCents, String currency) {
  final format = NumberFormat.currency(
    locale: kMarketLocale,
    name: currency,
    symbol: currency == kMarketCurrency ? kMarketCurrencySymbol : null,
  );
  if (amountCents.abs() < 1000000) format.turnOffGrouping();
  return format.format(amountCents / 100);
}

/// Formata um instante UTC na hora de Maputo. Requer
/// `initializeDateFormatting(kMarketLocale)` prévio (feito em `main`).
String formatDateTime(DateTime utc) => DateFormat.yMd(
  kMarketLocale,
).add_Hm().format(utc.toUtc().add(kMarketUtcOffset));
