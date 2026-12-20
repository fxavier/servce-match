package pt.servimatch.modules.payments.web.dto;

import pt.servimatch.modules.billing.Subscription;

import java.time.Instant;
import java.util.UUID;

/**
 * Espelha o schema {@code Subscription} do contrato ({@code docs/api/openapi.yaml}).
 * {@code currentPeriodStart}/{@code currentPeriodEnd} ficam a {@code null} para uma
 * subscrição ainda {@code PENDING} (nunca teve período); {@code payer} é sempre a
 * forma <b>mascarada</b> e {@code graceEndsAt} só existe em {@code PAST_DUE}
 * (ADR-0018 D13).
 *
 * <p>Este DTO não é usado para decidir nada: é uma cópia dos factos da
 * subscrição para o prestador ver. O <em>gating</em> em si nunca lê este
 * corpo de resposta — é resolvido no servidor por
 * {@code SubscriptionLifecycle.isVisibilityEligible}/{@code hasActiveSubscription}
 * (CLAUDE.md §4: a UI só espelha o que o servidor decide).
 */
public record SubscriptionResponse(
        UUID id,
        UUID providerId,
        UUID planId,
        String status,
        Instant currentPeriodStart,
        Instant currentPeriodEnd,
        boolean cancelAtPeriodEnd,
        MoneyDto agreedPrice,
        MaskedPayerDto payer,
        Instant graceEndsAt) {

    public static SubscriptionResponse from(Subscription subscription) {
        return new SubscriptionResponse(
                subscription.id(),
                subscription.providerId(),
                subscription.planId(),
                subscription.status().name(),
                subscription.currentPeriodStart(),
                subscription.currentPeriodEnd(),
                subscription.cancelAtPeriodEnd(),
                subscription.agreedAmountCents() == null ? null
                        : new MoneyDto(subscription.agreedAmountCents(), subscription.agreedCurrency()),
                subscription.payer() == null ? null : MaskedPayerDto.from(subscription.payer()),
                subscription.graceEndsAt());
    }
}
