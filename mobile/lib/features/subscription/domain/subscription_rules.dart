import '../../../core/network/generated/models/models.dart';

/// A graça terminou? `graceEndsAt` no passado (ou igual a agora) significa
/// graça terminada, mesmo com `status == PAST_DUE`: o cancelamento corre até
/// cerca de 55 min depois (ADR-0018 D30). Nunca se mostra "em graça" nesse caso.
bool graceHasEnded(Subscription s, DateTime now) {
  final end = s.graceEndsAt;
  return s.status == SubscriptionStatus.pastDue &&
      end != null &&
      !end.isAfter(now);
}

/// Em graça: `PAST_DUE` com `graceEndsAt` ainda no futuro.
bool isInGrace(Subscription s, DateTime now) {
  final end = s.graceEndsAt;
  return s.status == SubscriptionStatus.pastDue &&
      end != null &&
      end.isAfter(now);
}

/// "Pagar agora" só faz sentido para `PENDING`/`PAST_DUE` e com pagador
/// definido (sem pagador o servidor recusa cobrar). O servidor continua a ser
/// a autoridade: a UI só espelha.
bool canPayNow(Subscription s) =>
    s.payer != null &&
    (s.status == SubscriptionStatus.pending ||
        s.status == SubscriptionStatus.pastDue);

final RegExp _msisdnPattern = RegExp(r'^\+2588[2-7][0-9]{7}$');

/// Normaliza a entrada do utilizador para o formato do contrato
/// (`+2588[2-7]XXXXXXX`). Aceita o número local de 9 dígitos, com ou sem
/// espaços, e o prefixo `+258`/`258`. Devolve `null` se for inválido.
String? normalizeMsisdn(String input) {
  var digits = input.replaceAll(RegExp(r'[\s-]'), '');
  if (digits.startsWith('+')) digits = digits.substring(1);
  if (digits.startsWith('258') && digits.length == 12) {
    digits = digits.substring(3);
  }
  final candidate = '+258$digits';
  return _msisdnPattern.hasMatch(candidate) ? candidate : null;
}

/// Declarar/retirar a não renovação só se oferece com a subscrição `ACTIVE`
/// ou `PAST_DUE` (o servidor responde `409` nas outras); a UI só espelha.
bool canManageRenewal(Subscription s) =>
    s.status == SubscriptionStatus.active ||
    s.status == SubscriptionStatus.pastDue;
