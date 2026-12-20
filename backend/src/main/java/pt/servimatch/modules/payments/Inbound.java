package pt.servimatch.modules.payments;

import java.time.Instant;
import java.util.Optional;

/**
 * Resultado de {@link PaymentGateway#receive}: ou o corpo foi verificado
 * (assinatura e <i>timestamp</i>) e interpretado, ou foi rejeitado e não
 * transporta estado nenhum.
 */
public sealed interface Inbound {

    /** Razão de {@link Rejected} para um corpo de assinatura válida mas ilegível. */
    String MALFORMED = "malformed payload";

    /**
     * @param eventId    identificador do evento do gateway (idempotência por {@code raw_event_id})
     * @param ref        a nossa referência, quando o evento a traz; vazio se não correlaciona
     * @param occurredAt instante do evento segundo o gateway (verificado)
     * @param eventType  tipo normalizado em minúsculas (ex.: {@code payment.success})
     */
    record Verified(String eventId, Optional<ChargeRef> ref, ChargeStatus status, Instant occurredAt, String eventType)
            implements Inbound {
    }

    /**
     * @param reason      razão curta, sem corpo nem PII
     * @param eventIdHint identificador <b>alegado</b> pelo remetente, não confiável; só para auditoria
     */
    record Rejected(String reason, String eventIdHint) implements Inbound {

        /** {@code true} quando a assinatura era válida mas o corpo não se deixa interpretar (→ 400, não 401). */
        public boolean malformed() {
            return MALFORMED.equals(reason);
        }
    }
}
