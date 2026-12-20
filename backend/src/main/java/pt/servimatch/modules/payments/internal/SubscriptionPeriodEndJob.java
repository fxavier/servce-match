package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.payments.ChargeOutcome;
import pt.servimatch.modules.payments.SubscriptionCharging;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Clock;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Renovação conduzida por nós (ADR-0018 D4): no fim do período não há débito
 * automático em carteira móvel, pelo que cada ciclo é um push novo. Para cada
 * subscrição {@code ACTIVE} com período terminado e sem não-renovação, pede a
 * cobrança ao ponto único {@link SubscriptionCharging#charge} — que a passa a
 * {@code PAST_DUE} com graça e envia o push. O estado nunca muda aqui.
 *
 * <p>Substitui o job antigo (que marcava {@code PAST_DUE} sem graça e competia com
 * o {@code NonRenewalPeriodEndJob}). Uma falha numa subscrição não pára as outras;
 * só se regista a contagem por desfecho — nunca o pagador.
 */
@Component
public class SubscriptionPeriodEndJob {

    private static final Logger log = LoggerFactory.getLogger(SubscriptionPeriodEndJob.class);

    static final int BATCH = 100;

    private final SubscriptionLifecycle subscriptionLifecycle;
    private final SubscriptionCharging subscriptionCharging;
    private final Clock clock;

    @Autowired
    public SubscriptionPeriodEndJob(SubscriptionLifecycle subscriptionLifecycle, SubscriptionCharging subscriptionCharging) {
        this(subscriptionLifecycle, subscriptionCharging, Clock.systemUTC());
    }

    public SubscriptionPeriodEndJob(SubscriptionLifecycle subscriptionLifecycle, SubscriptionCharging subscriptionCharging,
                                    Clock clock) {
        this.subscriptionLifecycle = subscriptionLifecycle;
        this.subscriptionCharging = subscriptionCharging;
        this.clock = clock;
    }

    @Scheduled(cron = "${SERVIMATCH_BILLING_PERIOD_END_CRON:0 */15 * * * *}")
    public Map<ChargeOutcome, Integer> sweepPeriodEnds() {
        List<UUID> due = subscriptionLifecycle.findDueForRenewal(clock.instant(), BATCH);
        Map<ChargeOutcome, Integer> counts = new EnumMap<>(ChargeOutcome.class);
        int failed = 0;
        for (UUID subscriptionId : due) {
            try {
                counts.merge(subscriptionCharging.charge(subscriptionId), 1, Integer::sum);
            } catch (RuntimeException e) {
                failed++;
                log.error("Renewal charge failed for a subscription (correlation_id={}, subscriptionId={}, error={})",
                        CorrelationIdSupport.currentOrNull(), subscriptionId, e.getClass().getSimpleName());
            }
        }
        if (!due.isEmpty()) {
            log.info("Renewal sweep done (due={}, outcomes={}, failed={})", due.size(), counts, failed);
        }
        return counts;
    }
}
