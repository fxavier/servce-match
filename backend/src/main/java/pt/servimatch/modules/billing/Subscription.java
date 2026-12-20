package pt.servimatch.modules.billing;

import java.time.Instant;
import java.util.UUID;

/**
 * Subscrição de um prestador a um {@link SubscriptionPlan} (ARQUITETURA
 * §12.1, §9.2).
 *
 * <p>{@code agreedAmountCents}/{@code agreedCurrency} são o preço acordado no
 * checkout (ADR-0018 D8); {@code payer} (anulável) é o pagador, PII mascarada
 * em {@code toString}; {@code graceEndsAt} só existe em {@code PAST_DUE} de
 * renovação (D13).
 */
public record Subscription(
        UUID id,
        UUID providerId,
        UUID planId,
        SubscriptionStatus status,
        Instant currentPeriodStart,
        Instant currentPeriodEnd,
        boolean cancelAtPeriodEnd,
        Instant createdAt,
        Instant updatedAt,
        Long agreedAmountCents,
        String agreedCurrency,
        PayerAccount payer,
        Instant graceEndsAt) {

    /** Janela de cobrança de renovação (ADR-0018 D35). Não é visibilidade: ver D13. */
    public boolean renewalChargeWindowOpen(Instant now) {
        return status == SubscriptionStatus.PAST_DUE && graceEndsAt != null && now.isBefore(graceEndsAt);
    }
}
