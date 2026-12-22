import 'package:intl/intl.dart';

import '../../../core/locale/market_locale.dart';

DateTime _maputo(DateTime utc) => utc.toUtc().add(kMarketUtcOffset);

/// Hora de uma mensagem/conversa na lista: só `HH:mm` se for hoje (em
/// Africa/Maputo), senão `dd/MM/yyyy`. [now] só existe para os testes.
/// Requer `initializeDateFormatting(kMarketLocale)` (feito em `main`).
String formatChatTime(DateTime utc, {DateTime? now}) {
  final local = _maputo(utc);
  final today = _maputo(now ?? DateTime.now());
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay
      ? DateFormat.Hm(kMarketLocale).format(local)
      : DateFormat.yMd(kMarketLocale).format(local);
}

/// Iniciais para o avatar genérico (nunca uma foto): até duas letras.
String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  String first(String s) => String.fromCharCode(s.runes.first).toUpperCase();
  if (parts.length == 1) return first(parts.first);
  return first(parts.first) + first(parts.last);
}
