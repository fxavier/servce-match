/// Máscara para `toString()` dos modelos que transportam o número completo
/// do pagador (`payerMsisdn`): nunca o número inteiro em logs, excepções ou
/// relatórios de falhas (CLAUDE.md §4). Mostra só os 2 últimos dígitos.
String maskMsisdnForLog(String msisdn) {
  final digits = msisdn.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 4) return '••';
  return '••${digits.substring(digits.length - 2)}';
}
