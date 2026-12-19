package pt.servimatch.modules.billing;

import java.time.Instant;
import java.util.UUID;

/**
 * O que cobrar, a quem e a que ciclo. {@code cycleStart} é {@code null} na
 * primeira cobrança; numa renovação é o fim do período anterior (âncora fixa,
 * ADR-0018 D15). O montante é sempre o preço acordado (D8).
 */
public record ChargeTicket(
        UUID subscriptionId,
        UUID providerId,
        Instant cycleStart,
        long amountCents,
        String currency,
        PayerAccount payer) {
}
