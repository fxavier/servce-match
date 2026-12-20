package pt.servimatch.modules.billing;

import java.time.Instant;
import java.util.Collection;
import java.util.Set;
import java.util.UUID;

/**
 * Porta de domínio de {@code billing}, implementada por {@code payments} (ADR-0018 D34): responde ao
 * {@code GraceExpiryJob} se uma subscrição ainda tem cobrança por resolver. {@code billing} não tem
 * implementação por omissão: sem o <i>bean</i> de {@code payments}, o arranque falha.
 */
public interface UnsettledChargeQuery {

    /**
     * Subconjunto de {@code subscriptionIds} com pelo menos uma cobrança por resolver em {@code now}
     * (ADR-0018 D34). Coleção vazia → conjunto vazio, sem consulta. Erro → exceção; nunca um conjunto
     * vazio (seria falha aberta).
     */
    Set<UUID> subscriptionsWithUnsettledCharge(Collection<UUID> subscriptionIds, Instant now);
}
