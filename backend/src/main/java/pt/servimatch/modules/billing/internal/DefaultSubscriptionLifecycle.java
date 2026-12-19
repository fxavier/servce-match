package pt.servimatch.modules.billing.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.ChargeTicket;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.PaymentApplication;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionPlan;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.SubscriptionVisibilitySql;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;
import pt.servimatch.modules.billing.events.SubscriptionChargeRequested;
import pt.servimatch.modules.billing.events.SubscriptionExpired;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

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
@SuppressWarnings("removal")
public class DefaultSubscriptionLifecycle implements SubscriptionLifecycle {

    private static final Logger log = LoggerFactory.getLogger(DefaultSubscriptionLifecycle.class);

    private final JdbcSubscriptionPlanRepository planRepository;
    private final JdbcSubscriptionRepository subscriptionRepository;
    private final ApplicationEventPublisher events;

    public DefaultSubscriptionLifecycle(JdbcSubscriptionPlanRepository planRepository,
                                         JdbcSubscriptionRepository subscriptionRepository,
                                         ApplicationEventPublisher events) {
        this.planRepository = planRepository;
        this.subscriptionRepository = subscriptionRepository;
        this.events = events;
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

    @Deprecated(forRemoval = true)
    @Override
    public Optional<Subscription> findByGatewaySubscriptionId(String gateway, String gatewaySubscriptionId) {
        return subscriptionRepository.findByGatewaySubscriptionId(gateway, gatewaySubscriptionId);
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription createPending(UUID providerId, UUID planId, String gateway) {
        // Um prestador tem no máximo uma subscrição não-terminal — invariante
        // garantido no schema por uq_subscription_provider_non_terminal. Sem
        // esta verificação, um duplo clique chegava ao INSERT e rebentava com
        // violação de integridade (500), em vez de reutilizar.
        Optional<Subscription> existing = subscriptionRepository.findNonTerminalByProvider(providerId);
        if (existing.isPresent()) {
            return reuseOrKeep(existing.get(), planId, gateway);
        }
        Optional<Subscription> created = subscriptionRepository.insertPending(providerId, planId, gateway);
        if (created.isPresent()) {
            log.info("Subscription created as PENDING (correlation_id={}, subscriptionId={}, gateway={})",
                    CorrelationIdSupport.currentOrNull(), created.get().id(), gateway);
            return created.get();
        }
        // Vazio significa que dois pedidos em paralelo passaram ambos a
        // verificação acima e o índice único arbitrou. O perdedor lê a linha
        // vencedora — é por isto que a garantia vive no schema e não apenas
        // nesta verificação em memória.
        log.info("Concurrent subscription creation resolved by unique index (correlation_id={}, providerId={})",
                CorrelationIdSupport.currentOrNull(), providerId);
        return subscriptionRepository.findNonTerminalByProvider(providerId)
                .map(winner -> reuseOrKeep(winner, planId, gateway))
                .orElseThrow(() -> new IllegalStateException(
                        "Insert skipped by ON CONFLICT but no non-terminal subscription found for provider " + providerId));
    }

    /**
     * Reaproveita a subscrição não-terminal existente. Se ainda está
     * {@code PENDING} (nada pago), reaponta-a ao plano e gateway agora
     * pedidos — o prestador mudou de ideias entre cliques e deve ficar com o
     * que escolheu por último. Se já está {@code ACTIVE}/{@code PAST_DUE},
     * devolve-a intacta: quem chama decide o que responder, mas nada aqui
     * altera uma subscrição que já foi paga.
     */
    private Subscription reuseOrKeep(Subscription existing, UUID planId, String gateway) {
        if (existing.status() != SubscriptionStatus.PENDING) {
            return existing;
        }
        log.info("Reusing existing PENDING subscription instead of creating a second (correlation_id={}, subscriptionId={})",
                CorrelationIdSupport.currentOrNull(), existing.id());
        return subscriptionRepository.repointPending(existing.id(), planId, gateway);
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription attachGatewayIds(UUID subscriptionId, String gatewayCustomerId, String gatewaySubscriptionId) {
        return subscriptionRepository.attachGatewayIds(subscriptionId, gatewayCustomerId, gatewaySubscriptionId);
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription activate(UUID subscriptionId, Instant periodStart, Instant periodEnd, Instant eventOccurredAt) {
        boolean applied = subscriptionRepository.transition(
                subscriptionId,
                List.of(SubscriptionStatus.PENDING, SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE),
                SubscriptionStatus.ACTIVE,
                periodStart, periodEnd, null);
        Subscription current = subscriptionRepository.findById(subscriptionId).orElseThrow();
        if (applied) {
            events.publishEvent(new SubscriptionActivated(
                    current.id(), current.providerId(), current.planId(),
                    current.currentPeriodStart(), current.currentPeriodEnd(), eventOccurredAt));
        } else {
            log.info("Activation ignored: subscription already terminal or not found (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), subscriptionId);
        }
        return current;
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription markPastDue(UUID subscriptionId, Instant eventOccurredAt) {
        boolean applied = subscriptionRepository.transition(
                subscriptionId,
                List.of(SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE),
                SubscriptionStatus.PAST_DUE,
                null, null, null);
        Subscription current = subscriptionRepository.findById(subscriptionId).orElseThrow();
        if (applied) {
            events.publishEvent(new SubscriptionPastDue(current.id(), current.providerId(), eventOccurredAt));
        }
        return current;
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription expire(UUID subscriptionId, Instant eventOccurredAt) {
        boolean applied = subscriptionRepository.transition(
                subscriptionId,
                List.of(SubscriptionStatus.ACTIVE, SubscriptionStatus.PENDING),
                SubscriptionStatus.EXPIRED,
                null, null, null);
        Subscription current = subscriptionRepository.findById(subscriptionId).orElseThrow();
        if (applied) {
            events.publishEvent(new SubscriptionExpired(current.id(), current.providerId(), eventOccurredAt));
        }
        return current;
    }

    @Deprecated(forRemoval = true)
    @Override
    @Transactional
    public Subscription cancel(UUID subscriptionId, Instant eventOccurredAt) {
        boolean applied = subscriptionRepository.transition(
                subscriptionId,
                List.of(SubscriptionStatus.PENDING, SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE),
                SubscriptionStatus.CANCELLED,
                null, null, null);
        Subscription current = subscriptionRepository.findById(subscriptionId).orElseThrow();
        if (applied) {
            events.publishEvent(new SubscriptionCancelled(current.id(), current.providerId(), eventOccurredAt));
        }
        return current;
    }

    // --- ADR-0018: pagador, preço acordado, ciclo de renovação ---

    @Override
    @Transactional
    public Subscription createPending(UUID providerId, UUID planId, PayerAccount payer) {
        SubscriptionPlan plan = planRepository.findById(planId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown plan"));
        if (!plan.active()) {
            throw new IllegalArgumentException("Plan is not active");
        }
        Optional<Subscription> existing = subscriptionRepository.findNonTerminalByProvider(providerId);
        if (existing.isPresent()) {
            return reuseOrKeep(existing.get(), planId, payer);
        }
        Optional<Subscription> created = subscriptionRepository.insertPending(providerId, planId, payer);
        if (created.isPresent()) {
            log.info("Subscription created as PENDING (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), created.get().id());
            return created.get();
        }
        // Corrida entre dois checkouts: o índice único arbitrou; o perdedor lê a vencedora.
        return subscriptionRepository.findNonTerminalByProvider(providerId)
                .map(winner -> reuseOrKeep(winner, planId, payer))
                .orElseThrow(() -> new IllegalStateException(
                        "Insert skipped by ON CONFLICT but no non-terminal subscription found for provider " + providerId));
    }

    private Subscription reuseOrKeep(Subscription existing, UUID planId, PayerAccount payer) {
        if (existing.status() != SubscriptionStatus.PENDING) {
            return existing;
        }
        log.info("Reusing existing PENDING subscription instead of creating a second (correlation_id={}, subscriptionId={})",
                CorrelationIdSupport.currentOrNull(), existing.id());
        return subscriptionRepository.repointPending(existing.id(), planId, payer);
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
        // D20: o preço é o acordado; o plano (ativo ou não) só serve de recurso para linhas antigas sem preço.
        long amountCents;
        String currency;
        if (s.agreedAmountCents() != null) {
            amountCents = s.agreedAmountCents();
            currency = s.agreedCurrency();
        } else {
            SubscriptionPlan plan = planRepository.findById(s.planId()).orElseThrow();
            log.info("Subscription without agreed price, falling back to the plan price (correlation_id={}, subscriptionId={})",
                    CorrelationIdSupport.currentOrNull(), s.id());
            amountCents = plan.priceAmountCents();
            currency = plan.priceCurrency();
        }
        return Optional.of(new ChargeTicket(s.id(), s.providerId(), first ? null : s.currentPeriodEnd(),
                amountCents, currency, s.payer()));
    }

    @Override
    public void chargeRequested(UUID subscriptionId, Instant cycleStart, Instant expiresAt) {
        Subscription subscription = subscriptionRepository.findById(subscriptionId).orElseThrow();
        events.publishEvent(new SubscriptionChargeRequested(
                subscription.id(), subscription.providerId(), cycleStart, expiresAt, Instant.now()));
    }

    @Override
    @Transactional
    public PaymentApplication confirmPayment(UUID subscriptionId, Instant cycleStart, Instant paidAt) {
        Subscription current = subscriptionRepository.findById(subscriptionId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown subscription"));
        SubscriptionPlan plan = planRepository.findById(current.planId()).orElseThrow();
        Instant start = cycleStart == null ? paidAt : cycleStart;
        Instant end = BillingCalendar.addInterval(start, plan.billingInterval());
        boolean applied = cycleStart == null
                ? subscriptionRepository.applyFirstPayment(subscriptionId, start, end)
                : subscriptionRepository.applyRenewalPayment(subscriptionId, start, end);
        if (applied) {
            events.publishEvent(new SubscriptionActivated(
                    current.id(), current.providerId(), current.planId(), start, end, paidAt));
            return PaymentApplication.APPLIED;
        }
        Subscription after = subscriptionRepository.findById(subscriptionId).orElseThrow();
        if (after.status().isTerminal()) {
            return PaymentApplication.TERMINAL;
        }
        if (after.status() == SubscriptionStatus.PENDING) {
            throw new IllegalArgumentException("Cycle does not match a PENDING subscription");
        }
        return PaymentApplication.ALREADY_APPLIED;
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
    public boolean hasActiveSubscription(UUID providerId) {
        return subscriptionRepository.findNonTerminalByProvider(providerId)
                .map(s -> s.status() == SubscriptionStatus.ACTIVE)
                .orElse(false);
    }

    @Override
    public boolean isVisibilityEligible(UUID providerId) {
        return subscriptionRepository.isVisibilityEligible(
                providerId, SubscriptionVisibilitySql.DEFAULT_PERIOD_END_TOLERANCE_SECONDS);
    }

    @Deprecated(forRemoval = true)
    @Override
    public List<Subscription> findActiveSubscriptionsPastPeriodEnd(Instant now) {
        return subscriptionRepository.findExpiredCandidates(now);
    }

    @Deprecated(forRemoval = true)
    @Override
    public List<Subscription> findPastDueSubscriptions() {
        return subscriptionRepository.findPastDueCandidates();
    }

    @Override
    public List<Subscription> findByStatus(SubscriptionStatus status) {
        return subscriptionRepository.findByStatus(status);
    }
}
