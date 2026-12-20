package pt.servimatch.modules.billing.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.ChargeTicket;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.PaymentInProgressException;
import pt.servimatch.modules.billing.PaymentApplication;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionPlan;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.SubscriptionVisibilitySql;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;
import pt.servimatch.modules.billing.events.SubscriptionChargeRequested;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Predicate;

/**
 * Implementação de referência de {@link SubscriptionLifecycle}. Cada
 * transição é uma escrita condicional ({@code WHERE status IN (...)}) —
 * garante o invariante de estado terminal mesmo sob chamadas concorrentes
 * ou reentregas, sem depender de verificação prévia em memória.
 *
 * <p>Este bean não precisa de tratamento especial para contextos sem base
 * de dados: depende só de {@link JdbcSubscriptionPlanRepository}/
 * {@link JdbcSubscriptionRepository}, que existem sempre (ver o javadoc
 * de {@link JdbcSubscriptionPlanRepository} sobre {@code Optional<JdbcClient>}).
 */
@Service
public class DefaultSubscriptionLifecycle implements SubscriptionLifecycle {

    private static final Logger log = LoggerFactory.getLogger(DefaultSubscriptionLifecycle.class);

    private final JdbcSubscriptionPlanRepository planRepository;
    private final JdbcSubscriptionRepository subscriptionRepository;
    private final ApplicationEventPublisher events;
    private final Clock clock;

    @Autowired
    public DefaultSubscriptionLifecycle(JdbcSubscriptionPlanRepository planRepository,
                                         JdbcSubscriptionRepository subscriptionRepository,
                                         ApplicationEventPublisher events) {
        this(planRepository, subscriptionRepository, events, Clock.systemUTC());
    }

    public DefaultSubscriptionLifecycle(JdbcSubscriptionPlanRepository planRepository,
                                         JdbcSubscriptionRepository subscriptionRepository,
                                         ApplicationEventPublisher events,
                                         Clock clock) {
        this.planRepository = planRepository;
        this.subscriptionRepository = subscriptionRepository;
        this.events = events;
        this.clock = clock;
    }

    @Override
    public List<SubscriptionPlan> listActivePlans() {
        return planRepository.findActive();
    }

    @Override
    public Optional<SubscriptionPlan> findPlan(UUID planId) {
        return planRepository.findById(planId);
    }

    @Override
    public Optional<Subscription> findById(UUID subscriptionId) {
        return subscriptionRepository.findById(subscriptionId);
    }

    @Override
    public Optional<Subscription> findByProvider(UUID providerId) {
        return subscriptionRepository.findNonTerminalByProvider(providerId);
    }

    @Override
    public Optional<Subscription> findMostRecentByProvider(UUID providerId) {
        return subscriptionRepository.findMostRecentByProvider(providerId);
    }

    // --- ADR-0018: pagador, preço acordado, ciclo de renovação ---

    @Override
    @Transactional
    public Subscription createPending(UUID providerId, UUID planId, PayerAccount payer, Predicate<UUID> hasLivePush) {
        SubscriptionPlan plan = planRepository.findById(planId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown plan"));
        if (!plan.active()) {
            throw new IllegalArgumentException("Plan is not active");
        }
        Optional<Subscription> existing = subscriptionRepository.findNonTerminalByProvider(providerId);
        if (existing.isPresent()) {
            return reuseOrKeep(existing.get(), planId, payer, hasLivePush);
        }
        Optional<Subscription> created = subscriptionRepository.insertPending(providerId, planId, payer);
        if (created.isPresent()) {
            log.info("Subscription created as PENDING (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), created.get().id());
            return created.get();
        }
        // Corrida entre dois checkouts: o índice único arbitrou; o perdedor lê a vencedora.
        return subscriptionRepository.findNonTerminalByProvider(providerId)
                .map(winner -> reuseOrKeep(winner, planId, payer, hasLivePush))
                .orElseThrow(() -> new IllegalStateException(
                        "Insert skipped by ON CONFLICT but no non-terminal subscription found for provider " + providerId));
    }

    private Subscription reuseOrKeep(Subscription existing, UUID planId, PayerAccount payer, Predicate<UUID> hasLivePush) {
        if (existing.status() != SubscriptionStatus.PENDING) {
            return existing;
        }
        // Bloqueia primeiro (instrução própria) e só depois lê o estado e o facto "push vivo": beginCharge faz o
        // mesmo bloqueio antes de ler o preço, pelo que um push a abrir e um repoint nunca se cruzam.
        if (!subscriptionRepository.lockById(existing.id())) {
            return existing;
        }
        Subscription current = subscriptionRepository.findById(existing.id()).orElseThrow();
        if (current.status() != SubscriptionStatus.PENDING) {
            return current; // entretanto paga: o chamador responde "já subscrito"
        }
        log.info("Reusing existing PENDING subscription instead of creating a second (correlation_id={}, subscriptionId={})",
                CorrelationIdSupport.currentOrNull(), existing.id());
        if (hasLivePush.test(existing.id())) {
            // O preço acordado do push em curso mantém-se; só um retry idêntico é aceite.
            if (current.planId().equals(planId) && Objects.equals(current.payer(), payer)) {
                return current;
            }
            throw new PaymentInProgressException();
        }
        subscriptionRepository.repointPending(existing.id(), planId, payer);
        return subscriptionRepository.findById(existing.id()).orElseThrow();
    }

    @Override
    @Transactional
    public Subscription changePayer(UUID subscriptionId, PayerAccount payer) {
        if (!subscriptionRepository.updatePayer(subscriptionId, payer)) {
            requireExistingNonTerminal(subscriptionId);
        }
        return subscriptionRepository.findById(subscriptionId).orElseThrow();
    }

    /** Chamado quando uma escrita condicional não alterou nada: terminal → exceção; inexistente → exceção. */
    private Subscription requireExistingNonTerminal(UUID subscriptionId) {
        Subscription current = subscriptionRepository.findById(subscriptionId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown subscription"));
        if (current.status().isTerminal()) {
            throw new IllegalStateException("Subscription is terminal");
        }
        return current;
    }

    @Override
    @Transactional
    public Optional<ChargeTicket> beginCharge(UUID subscriptionId, Instant now) {
        // Bloqueia a linha antes de ler o preço acordado: serializa com o repoint do checkout (TOCTOU).
        if (!subscriptionRepository.lockById(subscriptionId)) {
            return Optional.empty();
        }
        Optional<Subscription> found = subscriptionRepository.findById(subscriptionId);
        if (found.isEmpty() || found.get().payer() == null) {
            return Optional.empty();
        }
        Subscription subscription = found.get();
        if (subscription.status() == SubscriptionStatus.ACTIVE && isRenewalDue(subscription, now)) {
            // Um só UPDATE condicional decide quem abre o ciclo; só o vencedor publica o evento.
            if (subscriptionRepository.openRenewalCycle(subscriptionId, now, BillingCalendar.GRACE.toSeconds())) {
                events.publishEvent(new SubscriptionPastDue(subscription.id(), subscription.providerId(), now));
            }
            subscription = subscriptionRepository.findById(subscriptionId).orElseThrow();
        }
        return ticketFor(subscription, now);
    }

    private static boolean isRenewalDue(Subscription s, Instant now) {
        return !s.cancelAtPeriodEnd() && s.currentPeriodEnd() != null && !s.currentPeriodEnd().isAfter(now);
    }

    private Optional<ChargeTicket> ticketFor(Subscription s, Instant now) {
        boolean first = s.status() == SubscriptionStatus.PENDING;
        boolean inGrace = s.status() == SubscriptionStatus.PAST_DUE
                && s.graceEndsAt() != null && s.graceEndsAt().isAfter(now);
        if (s.payer() == null || !(first || inGrace)) {
            return Optional.empty();
        }
        // D8/D20: cobra-se sempre o preço acordado, nunca o do plano corrente; sem preço acordado não há cobrança.
        if (s.agreedAmountCents() == null || s.agreedCurrency() == null) {
            throw new IllegalStateException("Subscription without agreed price: " + s.id());
        }
        return Optional.of(new ChargeTicket(s.id(), s.providerId(), first ? null : s.currentPeriodEnd(),
                s.agreedAmountCents(), s.agreedCurrency(), s.payer()));
    }

    @Override
    @Transactional
    public void chargeRequested(UUID subscriptionId, Instant cycleStart, Instant expiresAt) {
        Subscription subscription = subscriptionRepository.findById(subscriptionId).orElseThrow();
        events.publishEvent(new SubscriptionChargeRequested(
                subscription.id(), subscription.providerId(), cycleStart, expiresAt, clock.instant()));
    }

    @Override
    @Transactional
    public PaymentApplication confirmPayment(UUID subscriptionId, Instant cycleStart, Instant paidAt, long paidAmountCents) {
        Subscription current = subscriptionRepository.findById(subscriptionId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown subscription"));
        SubscriptionPlan plan = planRepository.findById(current.planId()).orElseThrow();
        Instant start = cycleStart == null ? paidAt : cycleStart;
        Instant end = BillingCalendar.addInterval(start, plan.billingInterval());
        boolean applied = cycleStart == null
                ? subscriptionRepository.applyFirstPayment(subscriptionId, start, end, paidAmountCents)
                : subscriptionRepository.applyRenewalPayment(subscriptionId, start, end, paidAt,
                        BillingCalendar.LATE_PAYMENT_TOLERANCE.toSeconds(), paidAmountCents);
        if (applied) {
            events.publishEvent(new SubscriptionActivated(
                    current.id(), current.providerId(), current.planId(), start, end, paidAt));
            return PaymentApplication.APPLIED;
        }
        return classifyUnappliedPayment(subscriptionRepository.findById(subscriptionId).orElseThrow(), cycleStart, paidAmountCents);
    }

    /**
     * O CAS não aplicou nada. Só é {@code ALREADY_APPLIED} se o ciclo foi mesmo
     * aplicado antes (primeira cobrança numa subscrição que já tem período, ou
     * {@code cycleStart < current_period_end}); {@code PAST_DUE} com o ciclo
     * corrente é pagamento fora da janela D28 (terminal, vai para operações);
     * qualquer outra divergência é um defeito de quem chama, não um no-op.
     */
    private PaymentApplication classifyUnappliedPayment(Subscription after, Instant cycleStart, long paidAmountCents) {
        if (after.status().isTerminal()) {
            return PaymentApplication.TERMINAL;
        }
        boolean applied = after.status() != SubscriptionStatus.PENDING
                && (cycleStart == null || cycleStart.isBefore(after.currentPeriodEnd()));
        if (applied) {
            return PaymentApplication.ALREADY_APPLIED;
        }
        if (after.agreedAmountCents() == null || after.agreedAmountCents() != paidAmountCents) {
            log.warn("AMOUNT_MISMATCH: paid amount differs from the agreed price, not applied (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), after.id());
            return PaymentApplication.AMOUNT_MISMATCH;
        }
        if (after.status() == SubscriptionStatus.PAST_DUE && cycleStart != null
                && cycleStart.equals(after.currentPeriodEnd())) {
            log.warn("Payment outside the late-payment window (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), after.id());
            return PaymentApplication.TERMINAL;
        }
        log.warn("Payment cycle does not match the subscription: CYCLE_MISMATCH (correlation_id={}, subscriptionId={}, status={})",
                CorrelationIdSupport.currentOrNull(), after.id(), after.status());
        throw new IllegalArgumentException("CYCLE_MISMATCH: payment cycle does not match the subscription");
    }

    @Override
    public List<UUID> findDueForRenewal(Instant now, int limit) {
        return subscriptionRepository.findDueForRenewal(now, limit);
    }

    @Override
    @Transactional
    public Subscription declareNonRenewal(UUID subscriptionId) {
        return setNonRenewal(subscriptionId, true,
                List.of(SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE));
    }

    @Override
    @Transactional
    public Subscription withdrawNonRenewal(UUID subscriptionId) {
        return setNonRenewal(subscriptionId, false,
                List.of(SubscriptionStatus.PENDING, SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE));
    }

    private Subscription setNonRenewal(UUID subscriptionId, boolean declared, List<SubscriptionStatus> allowed) {
        if (!subscriptionRepository.setNonRenewal(subscriptionId, declared, allowed)) {
            Subscription current = requireExistingNonTerminal(subscriptionId);
            // Estado não-terminal fora do conjunto permitido (ex.: declarar em PENDING).
            throw new IllegalStateException("Non-renewal not allowed in status " + current.status());
        }
        return subscriptionRepository.findById(subscriptionId).orElseThrow();
    }

    @Override
    public boolean isVisibilityEligible(UUID providerId) {
        return subscriptionRepository.isVisibilityEligible(
                providerId, SubscriptionVisibilitySql.DEFAULT_PERIOD_END_TOLERANCE_SECONDS);
    }

    @Override
    public Optional<SubscriptionPlan> planInForce(UUID providerId) {
        Instant now = clock.instant();
        return subscriptionRepository.findNonTerminalByProvider(providerId)
                .filter(subscription -> setsPlan(subscription, now))
                .flatMap(subscription -> planRepository.findById(subscription.planId()));
    }

    /** D32: só ACTIVE ou PAST_DUE (este, enquanto a graça não esgotou; sem graça, falha fechada). */
    private static boolean setsPlan(Subscription subscription, Instant now) {
        return switch (subscription.status()) {
            case ACTIVE -> true;
            case PAST_DUE -> subscription.graceEndsAt() != null && subscription.graceEndsAt().isAfter(now);
            case PENDING, CANCELLED -> false;
        };
    }
}
