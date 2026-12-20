package pt.servimatch.modules.billing.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.UnsettledChargeQuery;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Fim da graça sem pagamento: {@code PAST_DUE → CANCELLED} (ADR-0018 D14).
 * A visibilidade já deixou de ser concedida na leitura quando
 * {@code grace_ends_at} passou (D13); este job só fixa o estado terminal, e só
 * depois de {@code grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN}
 * (D28, D30): um push enviado dentro da graça pode ainda ser pago, e a
 * reconciliação tem uma folga para o recuperar antes do estado terminal.
 *
 * <p>D34: além do tempo, o cancelamento é guardado pelo estado das cobranças. Uma candidata com cobrança
 * por resolver ({@link UnsettledChargeQuery}, implementada por {@code payments}) fica retida enquanto a
 * reconciliação ainda pode mudar o desfecho do ciclo, até ao teto
 * {@code grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_HOLD_LIMIT}, a partir do qual cancela-se sempre.
 * Se a porta falha, retêm-se todas as guardadas (falha fechada).
 *
 * <p>A consulta corre <b>fora</b> da transação do cancelamento (uma exceção SQL aborta a transação em curso);
 * o {@code UPDATE} e a publicação dos eventos correm numa só transação.
 */
@Component
public class GraceExpiryJob {

    private static final Logger log = LoggerFactory.getLogger(GraceExpiryJob.class);

    private static final Duration CANCEL_DELAY = BillingCalendar.LATE_PAYMENT_TOLERANCE.plus(BillingCalendar.CANCEL_MARGIN);
    private static final Duration FORCE_AFTER = BillingCalendar.LATE_PAYMENT_TOLERANCE.plus(BillingCalendar.CANCEL_HOLD_LIMIT);

    private final JdbcSubscriptionRepository repository;
    private final ApplicationEventPublisher events;
    private final UnsettledChargeQuery unsettledCharges;
    private final TransactionTemplate transaction;
    private final Clock clock;

    @Autowired
    public GraceExpiryJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events,
                          UnsettledChargeQuery unsettledCharges, PlatformTransactionManager transactionManager) {
        this(repository, events, unsettledCharges, transactionManager, Clock.systemUTC());
    }

    public GraceExpiryJob(JdbcSubscriptionRepository repository, ApplicationEventPublisher events,
                          UnsettledChargeQuery unsettledCharges, PlatformTransactionManager transactionManager, Clock clock) {
        this.repository = repository;
        this.events = events;
        this.unsettledCharges = unsettledCharges;
        this.transaction = new TransactionTemplate(transactionManager);
        this.clock = clock;
    }

    @Scheduled(cron = "${SERVIMATCH_BILLING_GRACE_EXPIRY_CRON:0 */10 * * * *}")
    public int run() {
        Instant now = clock.instant();
        List<JdbcSubscriptionRepository.GraceCandidate> candidates =
                repository.findGraceCancellationCandidates(now, CANCEL_DELAY.toSeconds());
        if (candidates.isEmpty()) {
            return 0;
        }
        Set<UUID> held = heldAmong(candidates, now);

        Set<UUID> forced = new HashSet<>();
        Set<UUID> toCancel = new HashSet<>();
        for (JdbcSubscriptionRepository.GraceCandidate candidate : candidates) {
            boolean force = candidate.graceEndsAt().plus(FORCE_AFTER).isBefore(now);
            if (force) {
                forced.add(candidate.id());
                toCancel.add(candidate.id());
                if (held.contains(candidate.id())) {
                    log.warn("GRACE_CANCEL_FORCED: hold limit reached with an unsettled charge, cancelling anyway (subscriptionId={})",
                            candidate.id());
                }
            } else if (!held.contains(candidate.id())) {
                toCancel.add(candidate.id());
            }
        }
        log.info("Grace cancellation candidates evaluated (candidates={}, held={}, forced={})",
                candidates.size(), held.size(), forced.size());

        if (toCancel.isEmpty()) {
            return 0;
        }
        Integer cancelled = transaction.execute(status -> {
            List<JdbcSubscriptionRepository.CancelledRow> rows = repository.cancelGraceExpired(toCancel, now, CANCEL_DELAY.toSeconds());
            rows.forEach(row -> events.publishEvent(new SubscriptionCancelled(row.id(), row.providerId(), now)));
            return rows.size();
        });
        int count = cancelled == null ? 0 : cancelled;
        if (count > 0) {
            log.info("Grace period exhausted, subscriptions cancelled (count={})", count);
        }
        return count;
    }

    /** Falha fechada: se a porta lança, todas as candidatas contam como retidas (as forçadas cancelam na mesma). */
    private Set<UUID> heldAmong(List<JdbcSubscriptionRepository.GraceCandidate> candidates, Instant now) {
        Set<UUID> ids = candidates.stream().map(JdbcSubscriptionRepository.GraceCandidate::id).collect(Collectors.toSet());
        try {
            return new HashSet<>(unsettledCharges.subscriptionsWithUnsettledCharge(ids, now));
        } catch (RuntimeException unavailable) {
            log.error("GRACE_CANCEL_GUARD_UNAVAILABLE: could not read unsettled charges, holding every guarded cancellation (error={})",
                    unavailable.getClass().getSimpleName());
            return ids;
        }
    }
}
