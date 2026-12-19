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

  test('formatMoney: outra moeda não usa o símbolo MTn', () {
    expect(formatMoney(100, 'USD'), isNot(contains('MTn')));
  });

  test('formatDateTime: converte UTC para a hora de Maputo (UTC+2)', () {
    final text = formatDateTime(DateTime.utc(2026, 12, 19, 22, 30));
    expect(text, contains('19/12/2026'.replaceFirst('19', '20')));
    expect(text, contains('00:30'));
  });
}
