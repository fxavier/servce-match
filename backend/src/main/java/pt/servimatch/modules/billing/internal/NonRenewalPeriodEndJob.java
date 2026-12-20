package pt.servimatch.modules.billing.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;

import java.time.Clock;
import java.time.Instant;
import java.util.List;

/**
 * Não-renovação alcançada: {@code ACTIVE}/{@code PAST_DUE} com {@code cancel_at_period_end}
 * e período terminado → {@code CANCELLED} (ADR-0018 D4: sem push quando a
 * não-renovação foi declarada).
 */
@Component
public class NonRenewalPeriodEndJob {

    private static final Logger log = LoggerFactory.getLogger(NonRenewalPeriodEndJob.class);

    private final JdbcSubscriptionRepository repository;
    private final ApplicationEventPublisher events;
    private final Clock clock;

    @Autowired
    public NonRenewalPeriodEndJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events) {
        this(repository, events, Clock.systemUTC());
    }

    public NonRenewalPeriodEndJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events, Clock clock) {
        this.repository = repository;
        this.events = events;
        this.clock = clock;
    }

    @Scheduled(cron = "${SERVIMATCH_BILLING_NON_RENEWAL_CRON:0 */10 * * * *}")
    @Transactional
    public int run() {
        Instant now = clock.instant();
        List<JdbcSubscriptionRepository.CancelledRow> cancelled = repository.cancelNonRenewed(now);
        cancelled.forEach(row -> events.publishEvent(new SubscriptionCancelled(row.id(), row.providerId(), now)));
        if (!cancelled.isEmpty()) {
            log.info("Non-renewal reached its period end, subscriptions cancelled (count={})", cancelled.size());
        }
        return cancelled.size();
    }
}
