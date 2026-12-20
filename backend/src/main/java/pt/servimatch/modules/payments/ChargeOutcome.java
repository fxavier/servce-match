package pt.servimatch.modules.payments;

/** Resultado de {@link SubscriptionCharging#charge}. */
public enum ChargeOutcome {
    /** O pedido de pagamento foi enviado (ou confirmado de imediato): o pagador aprova no telemóvel. */
    PUSH_SENT,
    /** Já existe um push vivo para este ciclo; nada foi enviado. */
    ALREADY_PENDING,
    /** Nada a cobrar agora (subscrição inexistente, sem pagador, dentro do período ou terminal). */
    NOT_CHARGEABLE,
    /** O gateway recusou (saldo, conta, limite). */
    PAYER_REJECTED,
    /** Sem resposta conclusiva; resolve-se por webhook ou reconciliação. */
    OUTCOME_UNKNOWN,
    /** Limite de pushes por subscrição atingido (por hora, por dia ou pausa depois de uma falha); ver {@link SubscriptionCharging#retryAfter}. */
    THROTTLED
}
