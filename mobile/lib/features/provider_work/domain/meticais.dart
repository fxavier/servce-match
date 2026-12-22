import '../../../core/locale/market_locale.dart';

final _plain = RegExp(r'^\d+(\.\d{1,2})?$');
final _spaces = RegExp(r'[\s  ]');
final _symbol = RegExp('MTn|MT', caseSensitive: false);

/// Converte o que o prestador escreveu (meticais) em cêntimos inteiros, sem
/// passar por `double`. Mesmas regras do web (`meticaisToCents`): espaços
/// (incl. os não separáveis) são ignorados; a vírgula é o decimal e o ponto só
/// é decimal com 1–2 dígitos finais. O que seja ambíguo (`1.500,00`,
/// `1.500`) é rejeitado em vez de adivinhado (erro de 100x). Um preço tem de
/// ser positivo. Devolve `null` se inválido.
int? parseMeticaisToCents(String input) {
  final compact = input.replaceAll(_spaces, '').replaceAll(_symbol, '');
  if (compact.contains(',') && compact.contains('.')) return null;
  final normalized = compact.replaceFirst(',', '.');
  if (!_plain.hasMatch(normalized)) return null;
  final parts = normalized.split('.');
  final fraction = parts.length == 2 ? parts[1].padRight(2, '0') : '00';
  final cents =
      BigInt.parse(parts[0]) * BigInt.from(100) + BigInt.parse(fraction);
  if (cents <= BigInt.zero || !cents.isValidInt) return null;
  return cents.toInt();
}

/// Último instante (UTC) do dia civil [day] em Africa/Maputo: a validade de um
/// orçamento "até dia X" inclui o dia X inteiro, na hora do mercado.
DateTime endOfDayMaputoUtc(DateTime day) => DateTime.utc(
  day.year,
  day.month,
  day.day,
  23,
  59,
  59,
).subtract(kMarketUtcOffset);
