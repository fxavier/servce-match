import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';

void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  test('formatMoney: MZN com símbolo MTn e vírgula decimal', () {
    final text = formatMoney(120000, 'MZN').replaceAll(RegExp(r'\s| '), '');
    expect(text, contains('1200,00'));
    expect(text, contains('MTn'));
  });

  // Mesmos casos de `web/site/src/lib/money.test.ts` (ADR-0017): só agrupa
  // a partir de 5 dígitos inteiros.
  test('formatMoney: agrupamento como o web e o CLDR pt', () {
    String plain(int cents) =>
        formatMoney(cents, 'MZN').replaceAll(RegExp('[  ]'), ' ');
    expect(plain(50000), '500,00 MTn');
    expect(plain(120000), '1200,00 MTn');
    expect(plain(999999), '9999,99 MTn');
    expect(plain(1234550), '12 345,50 MTn');
    expect(plain(1), '0,01 MTn');
  });

  test('formatMoney: outra moeda não usa o símbolo MTn', () {
    expect(formatMoney(100, 'USD'), isNot(contains('MTn')));
  });

  test('formatDateTime: converte UTC para a hora de Maputo (UTC+2)', () {
    final text = formatDateTime(DateTime.utc(2026, 12, 19, 22, 30));
    expect(text, contains('20/12/2026'));
    expect(text, contains('00:30'));
  });
}
