package pt.servimatch.modules.billing.events;

import java.time.Instant;
import java.util.UUID;

/**
 * Publicado quando um push de cobrança é enviado ao prestador (renovação ou
 * "pagar agora"). Consumido por {@code notifications} — aviso ao prestador ao
 * enviar o push (ADR-0018 D4/D12). Não transporta o número pagador (PII).
 *
 * @param cycleStart início do ciclo cobrado ({@code null} na primeira cobrança)
 * @param expiresAt  validade do pedido de pagamento no telemóvel
 */
public record SubscriptionChargeRequested(
        UUID subscriptionId,
        UUID providerId,
        Instant cycleStart,
        Instant expiresAt,
        Instant occurredAt) {
}
