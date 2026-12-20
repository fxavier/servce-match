package pt.servimatch.modules.billing;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import pt.servimatch.modules.billing.internal.GraceExpiryJob;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;

import javax.sql.DataSource;
import java.time.Clock;
import java.util.Set;

/**
 * Só em código de teste: uma porta (ADR-0018 D34) que nunca reporta cobranças por resolver, para os testes de
 * {@code billing} que exercem o cancelamento por tempo sem {@code payments}. Produção não tem equivalente.
 */
public final class NoUnsettledCharges {

    public static final UnsettledChargeQuery INSTANCE = (ids, now) -> Set.of();

    private NoUnsettledCharges() {
    }

    public static GraceExpiryJob graceJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events,
                                          DataSource dataSource, Clock clock) {
        return new GraceExpiryJob(repository, events, INSTANCE, new DataSourceTransactionManager(dataSource), clock);
    }
}
