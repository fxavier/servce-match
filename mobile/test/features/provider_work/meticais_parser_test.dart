import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/provider_work/domain/meticais.dart';

void main() {
  group('parseMeticaisToCents', () {
    test('aceita espaços como separador de milhares e vírgula decimal', () {
      expect(parseMeticaisToCents('1 200,50'), 120050);
      expect(parseMeticaisToCents('1 200,50'), 120050);
      expect(parseMeticaisToCents('1 200,5'), 120050);
    });

    test('aceita ponto decimal com 1 ou 2 dígitos', () {
      expect(parseMeticaisToCents('1200.5'), 120050);
      expect(parseMeticaisToCents('1500.50'), 150050);
      expect(parseMeticaisToCents('75'), 7500);
    });

    test('não passa por double: 0,29 e 19,99 saem exatos', () {
      expect(parseMeticaisToCents('0,29'), 29);
      expect(parseMeticaisToCents('19.99'), 1999);
      expect(parseMeticaisToCents('1234567,89'), 123456789);
    });

    test('ignora o símbolo da moeda', () {
      expect(parseMeticaisToCents('1500,00 MTn'), 150000);
    });

    test('rejeita o inválido em vez de adivinhar', () {
      for (final input in [
        '',
        '   ',
        'abc',
        '12,345',
        '1.500,00', // misto: 100x de erro se adivinhado
        '1.500',
        '1,2,3',
        '-5',
        '0',
        '0,00',
        '1e3',
        '99999999999999999999',
      ]) {
        expect(parseMeticaisToCents(input), isNull, reason: input);
      }
    });
  });

  test('endOfDayMaputoUtc devolve o fim do dia de Maputo em UTC', () {
    expect(
      endOfDayMaputoUtc(DateTime(2026, 3, 10)),
      DateTime.utc(2026, 3, 10, 21, 59, 59),
    );
  });
}
