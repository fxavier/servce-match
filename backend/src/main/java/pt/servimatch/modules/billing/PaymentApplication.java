package pt.servimatch.modules.billing;

/** Resultado de aplicar um pagamento confirmado à subscrição (ADR-0018 D15/D16). */
public enum PaymentApplication {
    /** A subscrição passou a {@code ACTIVE} com o novo período. */
    APPLIED,
    /** O ciclo já tinha sido aplicado: no-op. */
    ALREADY_APPLIED,
    /** A subscrição já é terminal: não reativa; quem chama marca o pagamento para operações (D16). */
    TERMINAL
}
