package pt.servimatch.modules.billing;

import java.time.Instant;
import java.util.UUID;

/**
 * Subscrição de um prestador a um {@link SubscriptionPlan} (ARQUITETURA
 * §12.1, §9.2). {@code gatewaySubscriptionId} é o identificador estável do
 * lado do gateway usado para correlacionar eventos de renovação (Stripe:
 * {@code subscription.id}; Eupago/IfthenPay: não aplicável — a correlação
 * por método *invoice-based* usa antes {@code Payment.gatewayPaymentId} por
 * ciclo, ver {@code modules.payments}).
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
        String gateway,
        String gatewayCustomerId,
        String gatewaySubscriptionId,
        Instant currentPeriodStart,
        Instant currentPeriodEnd,
        boolean cancelAtPeriodEnd,
        Instant createdAt,
        Instant updatedAt,
        Long agreedAmountCents,
        String agreedCurrency,
        PayerAccount payer,
        Instant graceEndsAt) {
}
