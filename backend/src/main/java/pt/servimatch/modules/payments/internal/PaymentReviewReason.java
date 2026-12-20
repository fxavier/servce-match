package pt.servimatch.modules.payments.internal;

/**
 * Motivo por que o domínio marcou um pagamento para revisão manual (ADR-0018 D16). Espelha o enum
 * {@code PaymentReviewReason} do contrato e o CHECK {@code payment_review_reason_check} (V27): um valor
 * novo exige contrato e migração novos.
 */
public enum PaymentReviewReason {
    AMOUNT_MISMATCH,
    DUPLICATE_PAYMENT,
    PAID_AFTER_TERMINAL,
    CYCLE_MISMATCH,
    SUBSCRIPTION_DELETED,
    STUCK_LIVE_PUSH
}
