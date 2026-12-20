package pt.servimatch.modules.payments.internal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.billing.UnsettledChargeQuery;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.Collection;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

/**
 * Única implementação de {@link UnsettledChargeQuery} (ADR-0018 D34). Uma subscrição tem cobrança por
 * resolver quando existe um pagamento seu (a) vivo ({@code SUBMITTING}/{@code PENDING}, com
 * {@code expires_at} passado ou não) ou (b) com um evento verificado ainda por aplicar
 * ({@code RECEIVED}/{@code FAILED}) recebido dentro de {@link ReconciliationJob#RETRY_WINDOW}, seja qual
 * for o estado do pagamento. É exatamente o trabalho que a reconciliação ainda pode fazer.
 *
 * <p>Qualquer erro propaga-se: um conjunto vazio em caso de falha seria falha aberta.
 */
@Component
public class JdbcUnsettledChargeQuery implements UnsettledChargeQuery {

    private final JdbcClient jdbcClient;

    public JdbcUnsettledChargeQuery(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    @Override
    public Set<UUID> subscriptionsWithUnsettledCharge(Collection<UUID> subscriptionIds, Instant now) {
        if (subscriptionIds == null || subscriptionIds.isEmpty()) {
            return Set.of();
        }
        return new HashSet<>(jdbcClient.sql("""
                        SELECT DISTINCT p.subscription_id FROM payment p
                        WHERE p.subscription_id IN (:ids)
                          AND (p.status IN ('SUBMITTING', 'PENDING')
                               OR EXISTS (SELECT 1 FROM payment_gateway_event e
                                          WHERE e.transaction_id = p.transaction_id
                                            AND e.signature_verified = true
                                            AND e.processing_status IN ('RECEIVED', 'FAILED')
                                            AND e.received_at > :since))
                        """)
                .param("ids", subscriptionIds)
                .param("since", Timestamp.from(now.minus(ReconciliationJob.RETRY_WINDOW)))
                .query(UUID.class)
                .list());
    }
}
