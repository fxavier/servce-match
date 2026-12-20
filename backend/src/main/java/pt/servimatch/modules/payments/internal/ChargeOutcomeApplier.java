package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.billing.PaymentApplication;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * O <b>único</b> sítio onde um {@link ChargeStatus} muda estado (ADR-0018 D12):
 * resposta síncrona do gateway, webhook verificado e reconciliação aplicam o
 * mesmo código. Todas as escritas são condicionais ao estado de origem, pelo que
 * a repetição e a desordem de eventos são no-ops — um {@code Failed} atrasado
 * nunca regride um pagamento já {@code SUCCEEDED}, e um {@code Pending} tardio
 * nunca volta a abrir um concluído.
 *
 * <p>Só {@link ChargeStatus.Succeeded} chega a {@code billing}, e só por
 * {@link SubscriptionLifecycle#confirmPayment}. Uma falha (primeira cobrança ou
 * renovação) <b>não</b> toca na subscrição: a primeira fica {@code PENDING}, a
 * renovação fica em {@code PAST_DUE} dentro da graça, onde o prestador pode
 * "pagar agora".
 *
 * <p>Deliberadamente sem {@code @Transactional} global: {@code confirmPayment}
 * corre na sua transação e depois o pagamento passa a {@code SUCCEEDED} num só
 * {@code UPDATE}. Se o processo morrer entre os dois, o pagamento continua vivo
 * e a reconciliação volta a aplicar — {@code confirmPayment} é idempotente.
 * (Uma exceção de domínio dentro de uma transação partilhada marcá-la-ia
 * <i>rollback-only</i> e já não poderia ser tratada aqui.)
 */
@Component
public class ChargeOutcomeApplier {

    private static final Logger log = LoggerFactory.getLogger(ChargeOutcomeApplier.class);

    /** Idade mínima para concluir que um pedido {@code NotFound} no gateway nunca lá chegou. */
    static final Duration NOT_FOUND_AFTER = Duration.ofMinutes(10);

    private final JdbcPaymentRepository payments;
    private final SubscriptionLifecycle billing;
    private final Clock clock;

    @Autowired
    public ChargeOutcomeApplier(JdbcPaymentRepository payments, SubscriptionLifecycle billing) {
        this(payments, billing, Clock.systemUTC());
    }

    public ChargeOutcomeApplier(JdbcPaymentRepository payments, SubscriptionLifecycle billing, Clock clock) {
        this.payments = payments;
        this.billing = billing;
        this.clock = clock;
    }

    public void apply(ChargeRef ref, ChargeStatus status) {
        Optional<JdbcPaymentRepository.PaymentRow> found = payments.findByRef(ref);
        if (found.isEmpty()) {
            log.warn("Charge outcome for an unknown reference ignored (correlation_id={}, ref={})",
                    CorrelationIdSupport.currentOrNull(), ref);
            return;
        }
        JdbcPaymentRepository.PaymentRow row = found.get();
        switch (status) {
            case ChargeStatus.Pending ignored -> payments.transition(ref, Set.of(JdbcPaymentRepository.SUBMITTING), JdbcPaymentRepository.PENDING);
            case ChargeStatus.Succeeded succeeded -> succeed(row, succeeded.at());
            case ChargeStatus.Failed failed -> {
                if (payments.transition(ref, JdbcPaymentRepository.LIVE, JdbcPaymentRepository.FAILED)) {
                    log.info("Charge failed (correlation_id={}, ref={}, reason={})",
                            CorrelationIdSupport.currentOrNull(), ref, failed.reasonCode());
                }
            }
            case ChargeStatus.Expired ignored -> payments.transition(ref, JdbcPaymentRepository.LIVE, JdbcPaymentRepository.EXPIRED);
            case ChargeStatus.NotFound ignored -> failIfNeverReachedTheGateway(row);
            case ChargeStatus.Unreachable unreachable -> log.debug("Charge status unavailable, nothing applied (ref={}, reason={})",
                    ref, unreachable.reason());
        }
    }

    /**
     * Depois de {@code expires_at}: um desfecho conclusivo aplica-se normalmente;
     * {@code Pending}/{@code NotFound} do gateway depois do nosso TTL fecham o pedido
     * como {@code EXPIRED} (liberta o ciclo para um novo push). {@code Unreachable}
     * deixa-o vivo: marcar como expirado sem resposta do gateway permitia um segundo
     * push enquanto o primeiro ainda podia ser aprovado.
     */
    public void settleExpired(ChargeRef ref, ChargeStatus status) {
        switch (status) {
            case ChargeStatus.Pending ignored -> payments.transition(ref, JdbcPaymentRepository.LIVE, JdbcPaymentRepository.EXPIRED);
            case ChargeStatus.NotFound ignored -> payments.transition(ref, JdbcPaymentRepository.LIVE, JdbcPaymentRepository.EXPIRED);
            default -> apply(ref, status);
        }
    }

    private void succeed(JdbcPaymentRepository.PaymentRow row, Instant paidAt) {
        if (JdbcPaymentRepository.SUCCEEDED.equals(row.status())) {
            return;
        }
        UUID subscriptionId = row.subscriptionId();
        if (subscriptionId == null) {
            payments.markSucceeded(row.ref(), true);
            log.warn("Payment succeeded for a deleted subscription, flagged for operations (correlation_id={}, ref={})",
                    CorrelationIdSupport.currentOrNull(), row.ref());
            return;
        }
        boolean review;
        try {
            PaymentApplication result = billing.confirmPayment(subscriptionId, row.cycleStart(), paidAt);
            review = result != PaymentApplication.APPLIED;
            if (result == PaymentApplication.TERMINAL) {
                log.warn("PAID_AFTER_TERMINAL: payment succeeded after the subscription ended, flagged for operations "
                        + "(correlation_id={}, subscriptionId={}, ref={})",
                        CorrelationIdSupport.currentOrNull(), subscriptionId, row.ref());
            } else if (review) {
                // Outra referência já pagou este ciclo (ex.: dois pushes aprovados): cobrança duplicada, reembolso manual.
                log.warn("DUPLICATE_PAYMENT: this cycle was already paid by another charge, flagged for operations "
                        + "(correlation_id={}, subscriptionId={}, ref={})",
                        CorrelationIdSupport.currentOrNull(), subscriptionId, row.ref());
            }
        } catch (IllegalArgumentException mismatch) {
            // Dinheiro recebido que o domínio não consegue aplicar: nunca em loop de retentativas.
            review = true;
            log.warn("CYCLE_MISMATCH: payment succeeded but does not match the subscription cycle, flagged for operations "
                    + "(correlation_id={}, subscriptionId={}, ref={})",
                    CorrelationIdSupport.currentOrNull(), subscriptionId, row.ref());
        }
        payments.markSucceeded(row.ref(), review);
    }

    private void failIfNeverReachedTheGateway(JdbcPaymentRepository.PaymentRow row) {
        boolean oldEnough = row.createdAt().isBefore(clock.instant().minus(NOT_FOUND_AFTER));
        if (oldEnough && payments.transition(row.ref(), Set.of(JdbcPaymentRepository.SUBMITTING), JdbcPaymentRepository.FAILED)) {
            log.info("Charge never reached the gateway, failed as NOT_FOUND (correlation_id={}, ref={})",
                    CorrelationIdSupport.currentOrNull(), row.ref());
        }
    }
}
