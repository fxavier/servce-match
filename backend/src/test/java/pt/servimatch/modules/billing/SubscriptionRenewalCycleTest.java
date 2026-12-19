package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;
import pt.servimatch.modules.billing.events.SubscriptionChargeRequested;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.GraceExpiryJob;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.modules.billing.internal.NonRenewalPeriodEndJob;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Ciclo de renovação conduzido por nós (ADR-0018 D4/D8/D13-D16) contra Postgres
 * real. O estado é sempre levado por caminhos de produção
 * ({@code createPending → confirmPayment → beginCharge → confirmPayment/jobs});
 * a única escrita direta é {@code subscription_plan} (o escritor de produção
 * dos planos chega com o plano 004c) e a desativação de um plano, para D20.
 */
class SubscriptionRenewalCycleTest {

    private static final PayerAccount PAYER = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);

    private final JdbcClient jdbc = TestDatabase.jdbcClient();
    private final List<Object> events = new CopyOnWriteArrayList<>();
    private final JdbcSubscriptionRepository repository = new JdbcSubscriptionRepository(jdbc);
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbc), repository, (ApplicationEventPublisher) events::add);

    private UUID planId(long price) {
        return TestDatabase.createPlan(jdbc, price);
    }

    private Subscription pending(long price) {
        return lifecycle.createPending(TestDatabase.createProvider(jdbc), planId(price), PAYER);
    }

    /** Subscrição ACTIVE cujo período terminou há {@code endedAgo} (primeira cobrança paga há 1 mês + endedAgo). */
    private Subscription activeWithPeriodEndedAgo(Duration endedAgo) {
        Subscription subscription = pending(4500);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        assertThat(lifecycle.confirmPayment(subscription.id(), null, paidAt)).isEqualTo(PaymentApplication.APPLIED);
        events.clear();
        return lifecycle.findById(subscription.id()).orElseThrow();
    }

    private <T> List<T> eventsOf(Class<T> type, UUID subscriptionId) {
        return events.stream().filter(type::isInstance).map(type::cast)
                .filter(e -> subscriptionIdOf(e).equals(subscriptionId)).toList();
    }

    private static UUID subscriptionIdOf(Object event) {
        return switch (event) {
            case SubscriptionActivated e -> e.subscriptionId();
            case SubscriptionPastDue e -> e.subscriptionId();
            case SubscriptionCancelled e -> e.subscriptionId();
            case SubscriptionChargeRequested e -> e.subscriptionId();
            default -> throw new IllegalArgumentException();
        };
    }

    // --- D8 / AC5: preço acordado ---

    @Test
    void createPendingStoresTheAgreedPriceAndPayerAndLaterPlanPriceChangesDoNotMoveIt() {
        UUID plan = planId(4500);
        Subscription subscription = lifecycle.createPending(TestDatabase.createProvider(jdbc), plan, PAYER);

        assertThat(subscription.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(subscription.agreedAmountCents()).isEqualTo(4500L);
        assertThat(subscription.agreedCurrency()).isNotBlank();
        assertThat(subscription.payer()).isEqualTo(PAYER);

        // Escrita direta em subscription_plan: a transição sob teste é a da subscrição; o
        // escritor de produção do preço do plano (admin) chega com o plano 004c, com o seu teste.
        jdbc.sql("UPDATE subscription_plan SET price_amount_cents = 9900 WHERE id = :id").param("id", plan).update();

        ChargeTicket ticket = lifecycle.beginCharge(subscription.id(), Instant.now()).orElseThrow();
        assertThat(ticket.amountCents()).isEqualTo(4500L);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().agreedAmountCents()).isEqualTo(4500L);
    }

    @Test
    void repeatedCheckoutRepointsAPendingSubscriptionAndResnapshotsPriceAndPayer() {
        UUID provider = TestDatabase.createProvider(jdbc);
        Subscription first = lifecycle.createPending(provider, planId(4500), PAYER);
        PayerAccount other = new PayerAccount(Msisdn.parse("+258860000099"), MobileWallet.EMOLA);
        UUID secondPlan = planId(7000);

        Subscription second = lifecycle.createPending(provider, secondPlan, other);

        assertThat(second.id()).isEqualTo(first.id());
        assertThat(second.planId()).isEqualTo(secondPlan);
        assertThat(second.agreedAmountCents()).isEqualTo(7000L);
        assertThat(second.payer()).isEqualTo(other);
    }

    @Test
    void createPendingRejectsAnInactivePlanButRenewalOfAnExistingSubscriberStillCharges() {
        UUID plan = planId(4500);
        UUID provider = TestDatabase.createProvider(jdbc);
        Subscription subscription = lifecycle.createPending(provider, plan, PAYER);
        jdbc.sql("UPDATE subscription_plan SET active = false WHERE id = :id").param("id", plan).update();

        assertThatThrownBy(() -> lifecycle.createPending(TestDatabase.createProvider(jdbc), plan, PAYER))
                .isInstanceOf(IllegalArgumentException.class);
        // D20: plano desativado continua a cobrar o assinante existente ao preço acordado.
        assertThat(lifecycle.beginCharge(subscription.id(), Instant.now())).isPresent()
                .get().extracting(ChargeTicket::amountCents).isEqualTo(4500L);
    }

    // --- primeira cobrança ---

    @Test
    void firstCycleChargesThenConfirmsOnceAndNeverTwice() {
        Subscription subscription = pending(4500);
        ChargeTicket ticket = lifecycle.beginCharge(subscription.id(), Instant.now()).orElseThrow();
        assertThat(ticket.cycleStart()).isNull();
        assertThat(ticket.payer()).isEqualTo(PAYER);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(lifecycle.isVisibilityEligible(subscription.providerId())).isFalse();

        Instant paidAt = Instant.now().truncatedTo(ChronoUnit.MICROS);
        assertThat(lifecycle.confirmPayment(subscription.id(), null, paidAt)).isEqualTo(PaymentApplication.APPLIED);

        Subscription active = lifecycle.findById(subscription.id()).orElseThrow();
        assertThat(active.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(active.currentPeriodStart()).isEqualTo(paidAt);
        assertThat(active.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(paidAt, "MONTHLY"));
        assertThat(lifecycle.isVisibilityEligible(subscription.providerId())).isTrue();
        assertThat(eventsOf(SubscriptionActivated.class, subscription.id())).hasSize(1);

        assertThat(lifecycle.confirmPayment(subscription.id(), null, paidAt.plusSeconds(5)))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
        assertThat(eventsOf(SubscriptionActivated.class, subscription.id())).hasSize(1);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().currentPeriodEnd()).isEqualTo(active.currentPeriodEnd());
    }

    @Test
    void firstChargeFailureLeavesTheSubscriptionPendingNeverPastDue() {
        Subscription subscription = pending(4500);

        Subscription afterFailure = lifecycle.markPastDue(subscription.id(), Instant.now());

        assertThat(afterFailure.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(afterFailure.graceEndsAt()).isNull();
        assertThat(eventsOf(SubscriptionPastDue.class, subscription.id())).isEmpty();
        assertThat(lifecycle.beginCharge(subscription.id(), Instant.now())).isPresent();
    }

    // --- renovação D4/D13/D15 ---

    @Test
    void renewalOpensPastDueWithGraceAnchoredAtPreviousEndAndKeepsVisibilityDuringGrace() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        // Antes da renovação, período terminado: sem visibilidade.
        assertThat(lifecycle.isVisibilityEligible(active.providerId())).isFalse();

        ChargeTicket ticket = lifecycle.beginCharge(active.id(), Instant.now()).orElseThrow();

        assertThat(ticket.cycleStart()).isEqualTo(previousEnd);
        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.graceEndsAt()).isEqualTo(previousEnd.plus(BillingCalendar.GRACE));
        assertThat(eventsOf(SubscriptionPastDue.class, active.id())).hasSize(1);
        assertThat(lifecycle.isVisibilityEligible(active.providerId())).isTrue();

        // "pagar agora"/repetição: novo bilhete, sem segundo evento.
        assertThat(lifecycle.beginCharge(active.id(), Instant.now())).get()
                .extracting(ChargeTicket::cycleStart).isEqualTo(previousEnd);
        assertThat(eventsOf(SubscriptionPastDue.class, active.id())).hasSize(1);
    }

    @Test
    void paidWithinGraceActivatesTheNextPeriodFromThePreviousEndAndClearsGrace() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), Instant.now());
        events.clear();

        PaymentApplication result = lifecycle.confirmPayment(active.id(), previousEnd, previousEnd.plus(Duration.ofDays(2)));

        assertThat(result).isEqualTo(PaymentApplication.APPLIED);
        Subscription renewed = lifecycle.findById(active.id()).orElseThrow();
        assertThat(renewed.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(renewed.currentPeriodStart()).isEqualTo(previousEnd);
        assertThat(renewed.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(previousEnd, "MONTHLY"));
        assertThat(renewed.graceEndsAt()).isNull();
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).hasSize(1);
        assertThat(lifecycle.confirmPayment(active.id(), previousEnd, previousEnd.plus(Duration.ofDays(2))))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).hasSize(1);
    }

    @Test
    void activeInsideItsPeriodIsNotChargedAndIsNotDueForRenewal() {
        Subscription subscription = pending(4500);
        lifecycle.confirmPayment(subscription.id(), null, Instant.now());

        assertThat(lifecycle.beginCharge(subscription.id(), Instant.now())).isEmpty();
        assertThat(lifecycle.findDueForRenewal(Instant.now(), 1000)).doesNotContain(subscription.id());
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void dueForRenewalListsActiveWithEndedPeriodAndExcludesNonRenewal() {
        Subscription due = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Subscription declared = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.declareNonRenewal(declared.id());

        assertThat(lifecycle.findDueForRenewal(Instant.now(), 10_000)).contains(due.id()).doesNotContain(declared.id());
    }

    @Test
    void twoConcurrentConfirmationsOfTheSameCycleApplyExactlyOnce() throws Exception {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), Instant.now());
        events.clear();

        ExecutorService pool = Executors.newFixedThreadPool(2);
        try {
            CountDownLatch go = new CountDownLatch(1);
            Callable<PaymentApplication> task = () -> {
                go.await();
                return lifecycle.confirmPayment(active.id(), previousEnd, previousEnd.plusSeconds(60));
            };
            Future<PaymentApplication> a = pool.submit(task);
            Future<PaymentApplication> b = pool.submit(task);
            go.countDown();
            assertThat(List.of(a.get(), b.get()))
                    .containsExactlyInAnyOrder(PaymentApplication.APPLIED, PaymentApplication.ALREADY_APPLIED);
        } finally {
            pool.shutdownNow();
        }
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).hasSize(1);
    }

    // --- não-renovação ---

    @Test
    void declaredNonRenewalSuppressesThePushAndTheJobCancelsAtPeriodEnd() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.declareNonRenewal(active.id());
        assertThat(lifecycle.beginCharge(active.id(), Instant.now())).isEmpty();
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);

        new NonRenewalPeriodEndJob(repository, (ApplicationEventPublisher) events::add, Clock.systemUTC()).run();

        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(eventsOf(SubscriptionCancelled.class, active.id())).hasSize(1);
    }

    @Test
    void nonRenewalCanBeWithdrawnAndTerminalSubscriptionsRejectChanges() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.declareNonRenewal(active.id());
        assertThat(lifecycle.withdrawNonRenewal(active.id()).cancelAtPeriodEnd()).isFalse();
        assertThat(lifecycle.beginCharge(active.id(), Instant.now())).isPresent();

        lifecycle.cancel(active.id(), Instant.now());
        assertThatThrownBy(() -> lifecycle.declareNonRenewal(active.id())).isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> lifecycle.withdrawNonRenewal(active.id())).isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> lifecycle.changePayer(active.id(), PAYER)).isInstanceOf(IllegalStateException.class);
    }

    @Test
    void changePayerKeepsStateAndPeriod() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        PayerAccount other = new PayerAccount(Msisdn.parse("+258820000077"), MobileWallet.MKESH);

        Subscription changed = lifecycle.changePayer(active.id(), other);

        assertThat(changed.payer()).isEqualTo(other);
        assertThat(changed.status()).isEqualTo(active.status());
        assertThat(changed.currentPeriodEnd()).isEqualTo(active.currentPeriodEnd());
    }

    // --- D14/D16: fim da graça ---

    @Test
    void exhaustedGraceCancelsAndALatePaymentIsTerminalWithoutReactivation() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofDays(5));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), previousEnd.plusSeconds(1));
        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        assertThat(pastDue.graceEndsAt()).isBefore(Instant.now());
        // A graça já passou: a leitura nega mesmo antes de o job correr (D13).
        assertThat(lifecycle.isVisibilityEligible(active.providerId())).isFalse();
        assertThat(lifecycle.beginCharge(active.id(), Instant.now())).isEmpty();

        new GraceExpiryJob(repository, (ApplicationEventPublisher) events::add,
                Clock.fixed(Instant.now(), ZoneOffset.UTC)).run();

        Subscription cancelled = lifecycle.findById(active.id()).orElseThrow();
        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelled.graceEndsAt()).isNull();
        assertThat(eventsOf(SubscriptionCancelled.class, active.id())).hasSize(1);

        assertThat(lifecycle.confirmPayment(active.id(), previousEnd, Instant.now())).isEqualTo(PaymentApplication.TERMINAL);
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).isEmpty();
    }

    @Test
    void graceJobLeavesSubscriptionsStillInGraceAlone() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.beginCharge(active.id(), Instant.now());

        new GraceExpiryJob(repository, (ApplicationEventPublisher) events::add, Clock.systemUTC()).run();

        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
    }

    @Test
    void leavingARenewalPastDueThroughTheDeprecatedPathClearsGraceWithoutViolatingTheCheck() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.beginCharge(active.id(), Instant.now());
        assertThat(lifecycle.findById(active.id()).orElseThrow().graceEndsAt()).isNotNull();

        @SuppressWarnings("removal")
        Subscription cancelled = lifecycle.cancel(active.id(), Instant.now());

        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelled.graceEndsAt()).isNull();
    }

    // --- eventos e PII ---

    @Test
    void chargeRequestedPublishesAnEventWithoutThePayerNumber() {
        Subscription subscription = pending(4500);
        Instant expires = Instant.now().plusSeconds(120);

        lifecycle.chargeRequested(subscription.id(), null, expires);

        SubscriptionChargeRequested event = eventsOf(SubscriptionChargeRequested.class, subscription.id()).getFirst();
        assertThat(event.expiresAt()).isEqualTo(expires);
        assertThat(event.toString()).doesNotContain("840000012");
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void subscriptionAndPayerToStringNeverExposeTheNumber() {
        Subscription subscription = pending(4500);

        assertThat(subscription.toString()).doesNotContain("840000012").doesNotContain("+258840000012");
        assertThat(subscription.payer().toString()).doesNotContain("840000012");
    }

    @Test
    void confirmingAPendingSubscriptionWithARenewalCycleIsRejected() {
        Subscription subscription = pending(4500);
        assertThatThrownBy(() -> lifecycle.confirmPayment(subscription.id(), Instant.now(), Instant.now()))
                .isInstanceOf(IllegalArgumentException.class);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PENDING);
    }
}
