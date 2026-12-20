package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import pt.servimatch.modules.billing.ChargeTicket;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.payments.Charge;
import pt.servimatch.modules.payments.ChargeOutcome;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.modules.payments.SubscriptionCharging;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Persiste antes de chamar (ADR-0018 D12):
 *
 * <ol>
 *   <li><b>T1</b> (uma transação): {@code billing.beginCharge} aceita o ciclo
 *       (compare-and-set) e o pagamento {@code SUBMITTING} fica gravado com a
 *       referência de 12 caracteres. O índice único parcial garante um só push vivo
 *       por (subscrição, ciclo).</li>
 *   <li>Pedido ao gateway <b>fora de qualquer transação</b> — uma chamada HTTP lenta
 *       nunca segura ligações nem locks.</li>
 *   <li>O desfecho aplica-se pelo {@link ChargeOutcomeApplier}; o evento de "push
 *       enviado" sai de {@code billing} (sem o número pagador), numa transação
 *       própria para que o Modulith o entregue.</li>
 * </ol>
 *
 * <p>{@code beginCharge} de uma renovação move {@code ACTIVE → PAST_DUE} dentro de T1
 * mesmo que o HTTP falhe depois — intencional: a graça conta desde o fim do período
 * (ADR-0018 D4/D15). Quanto a um push vivo mas expirado, resolve-se antes de recusar
 * ("pagar agora" depois de expirar não espera pela reconciliação).
 */
@Service
public class DefaultSubscriptionCharging implements SubscriptionCharging {

    private static final Logger log = LoggerFactory.getLogger(DefaultSubscriptionCharging.class);

    /** Folga depois de {@code expires_at} antes de dar o push vivo por expirado (o webhook final pode demorar). */
    static final Duration EXPIRY_SLACK = Duration.ofMinutes(5);

    private final PaymentGateway gateway;
    private final SubscriptionLifecycle billing;
    private final JdbcPaymentRepository payments;
    private final ChargeOutcomeApplier applier;
    private final TransactionTemplate transactions;
    private final Duration pushTtl;
    private final Clock clock;
    private final SecureRandom random = new SecureRandom();

    @Autowired
    public DefaultSubscriptionCharging(@Qualifier("imaliway") PaymentGateway gateway,
                                       SubscriptionLifecycle billing,
                                       JdbcPaymentRepository payments,
                                       ChargeOutcomeApplier applier,
                                       PlatformTransactionManager transactionManager,
                                       PaymentsProperties properties) {
        this(gateway, billing, payments, applier, transactionManager, properties, Clock.systemUTC());
    }

    public DefaultSubscriptionCharging(PaymentGateway gateway,
                                       SubscriptionLifecycle billing,
                                       JdbcPaymentRepository payments,
                                       ChargeOutcomeApplier applier,
                                       PlatformTransactionManager transactionManager,
                                       PaymentsProperties properties,
                                       Clock clock) {
        this.gateway = gateway;
        this.billing = billing;
        this.payments = payments;
        this.applier = applier;
        this.transactions = new TransactionTemplate(transactionManager);
        this.pushTtl = properties.pushTtl();
        this.clock = clock;
    }

    @Override
    public ChargeOutcome charge(UUID subscriptionId) {
        Prepared prepared = prepare(subscriptionId);
        if (prepared.outcome() != null) {
            return prepared.outcome();
        }
        ChargeTicket ticket = prepared.ticket();
        ChargeStatus status = requestCharge(ticket, prepared);
        applier.apply(prepared.ref(), status);
        return switch (status) {
            case ChargeStatus.Pending ignored -> {
                transactions.executeWithoutResult(tx ->
                        billing.chargeRequested(subscriptionId, ticket.cycleStart(), prepared.expiresAt()));
                yield ChargeOutcome.PUSH_SENT;
            }
            case ChargeStatus.Succeeded ignored -> ChargeOutcome.PUSH_SENT;
            case ChargeStatus.Failed ignored -> ChargeOutcome.PAYER_REJECTED;
            case ChargeStatus.Expired ignored -> ChargeOutcome.PAYER_REJECTED;
            case ChargeStatus.NotFound ignored -> ChargeOutcome.OUTCOME_UNKNOWN;
            case ChargeStatus.Unreachable ignored -> ChargeOutcome.OUTCOME_UNKNOWN;
        };
    }

    @Override
    public Optional<Duration> retryAfter(UUID subscriptionId) {
        Instant now = clock.instant();
        return PushThrottle.retryAfter(payments.pushesSince(subscriptionId, now.minus(PushThrottle.WINDOW)), now);
    }

    @Override
    public boolean hasLivePush(UUID subscriptionId) {
        return payments.hasLivePush(subscriptionId);
    }

    /** T1, com uma segunda tentativa se o que o bloqueava era um push já expirado. */
    private Prepared prepare(UUID subscriptionId) {
        Prepared prepared = transactions.execute(tx -> openCycle(subscriptionId));
        if (prepared.outcome() == ChargeOutcome.ALREADY_PENDING && settleExpiredLivePush(prepared.ticket())) {
            prepared = transactions.execute(tx -> openCycle(subscriptionId));
        }
        return prepared;
    }

    private Prepared openCycle(UUID subscriptionId) {
        Instant now = clock.instant();
        Optional<ChargeTicket> ticket = billing.beginCharge(subscriptionId, now);
        if (ticket.isEmpty()) {
            return Prepared.of(ChargeOutcome.NOT_CHARGEABLE, null);
        }
        // Um push vivo já existente (ALREADY_PENDING) não conta como novo envio; senão aplica-se o limite (M1).
        if (payments.findLiveFor(ticket.get().subscriptionId(), ticket.get().cycleStart()).isEmpty()
                && PushThrottle.retryAfter(payments.pushesSince(subscriptionId, now.minus(PushThrottle.WINDOW)), now).isPresent()) {
            if (ticket.get().cycleStart() != null) {
                // Renovação bloqueada: a graça corre sem push; operações tem de o ver (sem número pagador).
                log.warn("Renewal push throttled, grace period is running (correlation_id={}, subscriptionId={})",
                        CorrelationIdSupport.currentOrNull(), subscriptionId);
            } else {
                log.info("Push throttled (correlation_id={}, subscriptionId={})", CorrelationIdSupport.currentOrNull(), subscriptionId);
            }
            return Prepared.of(ChargeOutcome.THROTTLED, ticket.get());
        }
        ChargeRef ref = ChargeRef.random(random);
        Instant expiresAt = now.plus(pushTtl);
        if (!payments.insertSubmitting(UUID.randomUUID(), ticket.get(), ref, now, expiresAt)) {
            return Prepared.of(ChargeOutcome.ALREADY_PENDING, ticket.get());
        }
        return new Prepared(null, ticket.get(), ref, expiresAt);
    }

    /** {@code true} se o push vivo estava expirado e ficou resolvido (o ciclo ficou livre ou concluído). */
    private boolean settleExpiredLivePush(ChargeTicket ticket) {
        Optional<JdbcPaymentRepository.PaymentRow> live = payments.findLiveFor(ticket.subscriptionId(), ticket.cycleStart());
        if (live.isEmpty() || live.get().expiresAt().plus(EXPIRY_SLACK).isAfter(clock.instant())) {
            return false;
        }
        ChargeRef ref = live.get().ref();
        applier.settleExpired(ref, safeStatus(ref));
        return true;
    }

    private ChargeStatus requestCharge(ChargeTicket ticket, Prepared prepared) {
        Charge charge = new Charge(prepared.ref(), ticket.amountCents(), ticket.currency(),
                ticket.payer().msisdn(), ticket.payer().wallet(), prepared.expiresAt());
        try {
            return gateway.requestCharge(charge);
        } catch (RuntimeException unexpected) {
            // Nunca a mensagem: pode transportar o pedido. O pagamento fica SUBMITTING e a reconciliação resolve-o.
            log.error("Gateway call failed unexpectedly (correlation_id={}, ref={}, error={})",
                    CorrelationIdSupport.currentOrNull(), prepared.ref(), unexpected.getClass().getSimpleName());
            return new ChargeStatus.Unreachable("unexpected error");
        }
    }

    private ChargeStatus safeStatus(ChargeRef ref) {
        try {
            return gateway.status(ref);
        } catch (RuntimeException unexpected) {
            log.error("Gateway status call failed unexpectedly (correlation_id={}, ref={}, error={})",
                    CorrelationIdSupport.currentOrNull(), ref, unexpected.getClass().getSimpleName());
            return new ChargeStatus.Unreachable("unexpected error");
        }
    }

    private record Prepared(ChargeOutcome outcome, ChargeTicket ticket, ChargeRef ref, Instant expiresAt) {

        static Prepared of(ChargeOutcome outcome, ChargeTicket ticket) {
            return new Prepared(outcome, ticket, null, null);
        }
    }
}
