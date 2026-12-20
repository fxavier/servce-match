package pt.servimatch.modules.billing;

/**
 * Ciclo de vida da subscrição (ARQUITETURA §12.1, ADR-0018 e adenda; renovação
 * conduzida por nós, sem débito automático).
 *
 * <pre>
 * (checkout) ──▶ PENDING ──pagamento verificado──▶ ACTIVE
 *                   ▲  │
 *                   └──┘ a primeira cobrança falha: continua PENDING (nunca PAST_DUE)
 *
 * ACTIVE ──fim do período, push de renovação──▶ PAST_DUE (graça de 3 dias, grace_ends_at)
 * PAST_DUE ──pagamento verificado──▶ ACTIVE (período ancorado no fim do anterior)
 * PAST_DUE ──graça esgotada sem pagamento──▶ CANCELLED
 * ACTIVE/PAST_DUE ──não-renovação (cancel_at_period_end)──▶ fim do período ──▶ CANCELLED
 * </pre>
 *
 * <p>Só um evento de pagamento verificado do gateway leva a {@code ACTIVE}.
 * {@code CANCELLED} é terminal: um pagamento tardio nunca a ressuscita, fica
 * registado e marcado para operações — ver {@code SubscriptionLifecycle}.
 * Não existe estado {@code EXPIRED}: foi escrito pelo antigo job de fim de período e a V25 converteu essas linhas em {@code CANCELLED} (D29, emendado).
 */
public enum SubscriptionStatus {
    PENDING,
    ACTIVE,
    PAST_DUE,
    CANCELLED;

    /** Estados que contam como "subscrição a pagar" para efeitos de visibilidade (grace em PAST_DUE). */
    public boolean grantsVisibility() {
        return this == ACTIVE || this == PAST_DUE;
    }

    public boolean isTerminal() {
        return this == CANCELLED;
    }
}
