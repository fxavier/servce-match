package pt.servimatch.modules.billing.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;

import java.time.Clock;
import java.time.Instant;
import java.util.List;

/**
 * Fim da graça sem pagamento: {@code PAST_DUE → CANCELLED} (ADR-0018 D14).
 * A visibilidade já deixou de ser concedida na leitura quando
 * {@code grace_ends_at} passou (D13); este job só fixa o estado terminal, e só
 * depois de {@code grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN}
 * (D28, D30): um push enviado dentro da graça pode ainda ser pago, e a
 * reconciliação tem uma folga para o recuperar antes do estado terminal.
 */
@Component
public class GraceExpiryJob {

    private static final Logger log = LoggerFactory.getLogger(GraceExpiryJob.class);

    private final JdbcSubscriptionRepository repository;
    private final ApplicationEventPublisher events;
    private final Clock clock;

    @Autowired
    public GraceExpiryJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events) {
        this(repository, events, Clock.systemUTC());
    }

    public GraceExpiryJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events, Clock clock) {
        this.repository = repository;
        this.events = events;
        this.clock = clock;
    }

    @Scheduled(cron = "${SERVIMATCH_BILLING_GRACE_EXPIRY_CRON:0 */10 * * * *}")
    @Transactional
    public int run() {
        Instant now = clock.instant();
        List<JdbcSubscriptionRepository.CancelledRow> cancelled = repository.cancelGraceExpired(now,
                BillingCalendar.LATE_PAYMENT_TOLERANCE.plus(BillingCalendar.CANCEL_MARGIN).toSeconds());
        cancelled.forEach(row -> events.publishEvent(new SubscriptionCancelled(row.id(), row.providerId(), now)));
        if (!cancelled.isEmpty()) {
            log.info("Grace period exhausted, subscriptions cancelled (count={})", cancelled.size());
        }
        return cancelled.size();
    }
}
