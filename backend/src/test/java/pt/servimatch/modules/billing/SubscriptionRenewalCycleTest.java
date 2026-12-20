package pt.servimatch.modules.billing;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;
import pt.servimatch.modules.billing.events.SubscriptionChargeRequested;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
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
        return lifecycle.createPending(TestDatabase.createProvider(jdbc), planId(price), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
    }

    /** Subscrição ACTIVE cujo período terminou há {@code endedAgo} (primeira cobrança paga há 1 mês + endedAgo). */
    private Subscription activeWithPeriodEndedAgo(Duration endedAgo) {
        Subscription subscription = pending(4500);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        assertThat(SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt)).isEqualTo(PaymentApplication.APPLIED);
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
        Subscription subscription = lifecycle.createPending(TestDatabase.createProvider(jdbc), plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH);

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
        Subscription first = lifecycle.createPending(provider, planId(4500), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
        PayerAccount other = new PayerAccount(Msisdn.parse("+258860000099"), MobileWallet.EMOLA);
        UUID secondPlan = planId(7000);

        Subscription second = lifecycle.createPending(provider, secondPlan, other, SubscriptionFixtures.NO_LIVE_PUSH);

        assertThat(second.id()).isEqualTo(first.id());
        assertThat(second.planId()).isEqualTo(secondPlan);
        assertThat(second.agreedAmountCents()).isEqualTo(7000L);
        assertThat(second.payer()).isEqualTo(other);
    }

    @Test
    void createPendingRejectsAnInactivePlanButRenewalOfAnExistingSubscriberStillCharges() {
        UUID plan = planId(4500);
        UUID provider = TestDatabase.createProvider(jdbc);
        Subscription subscription = lifecycle.createPending(provider, plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
        jdbc.sql("UPDATE subscription_plan SET active = false WHERE id = :id").param("id", plan).update();

        assertThatThrownBy(() -> lifecycle.createPending(TestDatabase.createProvider(jdbc), plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH))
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
        assertThat(SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt)).isEqualTo(PaymentApplication.APPLIED);

        Subscription active = lifecycle.findById(subscription.id()).orElseThrow();
        assertThat(active.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(active.currentPeriodStart()).isEqualTo(paidAt);
        assertThat(active.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(paidAt, "MONTHLY"));
        assertThat(lifecycle.isVisibilityEligible(subscription.providerId())).isTrue();
        assertThat(eventsOf(SubscriptionActivated.class, subscription.id())).hasSize(1);

        assertThat(SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt.plusSeconds(5)))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
        assertThat(eventsOf(SubscriptionActivated.class, subscription.id())).hasSize(1);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().currentPeriodEnd()).isEqualTo(active.currentPeriodEnd());
    }

    @Test
    void openingTheFirstChargeNeverMovesThePendingSubscriptionToPastDue() {
        // A falha da primeira cobrança (payments) não chama billing: a subscrição fica PENDING e o
        // bilhete pode ser pedido outra vez — SubscriptionChargingIntegrationTest cobre o lado do gateway.
        Subscription subscription = pending(4500);

        assertThat(lifecycle.beginCharge(subscription.id(), Instant.now())).isPresent();
        Subscription after = lifecycle.findById(subscription.id()).orElseThrow();

        assertThat(after.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(after.graceEndsAt()).isNull();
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

        PaymentApplication result = SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, previousEnd.plus(Duration.ofDays(2)));

        assertThat(result).isEqualTo(PaymentApplication.APPLIED);
        Subscription renewed = lifecycle.findById(active.id()).orElseThrow();
        assertThat(renewed.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(renewed.currentPeriodStart()).isEqualTo(previousEnd);
        assertThat(renewed.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(previousEnd, "MONTHLY"));
        assertThat(renewed.graceEndsAt()).isNull();
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).hasSize(1);
        assertThat(SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, previousEnd.plus(Duration.ofDays(2))))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).hasSize(1);
    }

    @Test
    void activeInsideItsPeriodIsNotChargedAndIsNotDueForRenewal() {
        Subscription subscription = pending(4500);
        SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, Instant.now());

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
                return SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, previousEnd.plusSeconds(60));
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

        lifecycle.declareNonRenewal(active.id());
        new NonRenewalPeriodEndJob(repository, (ApplicationEventPublisher) events::add, Clock.systemUTC()).run();
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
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

    // --- D35: janela de cobrança de renovação ---

    @Test
    void noPushOpensAfterGraceEndedEvenInsideTheLatePaymentTolerance() {
        Subscription active = activeWithPeriodEndedAgo(BillingCalendar.GRACE.plus(Duration.ofMinutes(5)));
        lifecycle.beginCharge(active.id(), active.currentPeriodEnd().plusSeconds(1));
        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        Instant now = Instant.now();
        assertThat(pastDue.graceEndsAt()).isBefore(now);
        assertThat(now).isBefore(pastDue.graceEndsAt().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE));

        assertThat(lifecycle.beginCharge(active.id(), now)).isEmpty();
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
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

        NoUnsettledCharges.graceJob(repository, (ApplicationEventPublisher) events::add, TestDatabase.dataSource(), Clock.fixed(Instant.now(), ZoneOffset.UTC)).run();

        Subscription cancelled = lifecycle.findById(active.id()).orElseThrow();
        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelled.graceEndsAt()).isNull();
        assertThat(eventsOf(SubscriptionCancelled.class, active.id())).hasSize(1);

        assertThat(SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, Instant.now())).isEqualTo(PaymentApplication.TERMINAL);
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(eventsOf(SubscriptionActivated.class, active.id())).isEmpty();
    }

    @Test
    void graceJobLeavesSubscriptionsStillInGraceAlone() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.beginCharge(active.id(), Instant.now());

        NoUnsettledCharges.graceJob(repository, (ApplicationEventPublisher) events::add, TestDatabase.dataSource(), Clock.systemUTC()).run();

        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
    }

    @Test
    void leavingARenewalPastDueByNonRenewalClearsGraceWithoutViolatingTheCheck() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        lifecycle.beginCharge(active.id(), Instant.now());
        assertThat(lifecycle.findById(active.id()).orElseThrow().graceEndsAt()).isNotNull();
        lifecycle.declareNonRenewal(active.id());

        // D27: quem declara não renovar não fica em graça.
        new NonRenewalPeriodEndJob(repository, (ApplicationEventPublisher) events::add, Clock.systemUTC()).run();

        Subscription cancelled = lifecycle.findById(active.id()).orElseThrow();
        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelled.graceEndsAt()).isNull();
    }

    // --- D28: tolerância de pagamento tardio (= TTL do push) ---

    /** PAST_DUE de renovação com a graça já passada; devolve (subscrição, fim da graça, início do ciclo). */
    private record LateScenario(Subscription subscription, Instant cycleStart, Instant graceEnd) {
    }

    private LateScenario pastDueWithElapsedGrace() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofDays(5));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), previousEnd.plusSeconds(1));
        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        assertThat(pastDue.graceEndsAt()).isEqualTo(previousEnd.plus(BillingCalendar.GRACE));
        return new LateScenario(pastDue, previousEnd, pastDue.graceEndsAt());
    }

    /**
     * Como {@link #pastDueWithElapsedGrace()}, mas com o ciclo no futuro do relógio real. Os testes de limite
     * conduzem o tempo por instantes explícitos; um {@code GraceExpiryJob} de relógio real (agendado, vivo em
     * qualquer contexto Spring em cache que partilhe esta base) cancelaria um cenário com graça já passada no
     * relógio real a meio do teste (issue #41). Aqui a graça só acaba daqui a ~27 dias, fora do seu alcance.
     */
    private LateScenario pastDueIsolatedFromTheRealClock() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofDays(-30));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), previousEnd.plusSeconds(1));
        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        assertThat(pastDue.graceEndsAt()).isEqualTo(previousEnd.plus(BillingCalendar.GRACE));
        return new LateScenario(pastDue, previousEnd, pastDue.graceEndsAt());
    }

    private static final Duration CANCEL_DELAY = BillingCalendar.LATE_PAYMENT_TOLERANCE.plus(BillingCalendar.CANCEL_MARGIN);

    private void runGraceJobAt(Instant at) {
        NoUnsettledCharges.graceJob(repository, (ApplicationEventPublisher) events::add, TestDatabase.dataSource(), Clock.fixed(at, ZoneOffset.UTC)).run();
    }

    @Test
    void paymentOneMinuteAfterGraceEndIsAppliedWhetherOrNotTheGraceJobRan() {
        for (boolean jobRan : new boolean[] {false, true}) {
            LateScenario s = pastDueIsolatedFromTheRealClock();
            Instant paidAt = s.graceEnd().plus(Duration.ofMinutes(1));
            if (jobRan) {
                runGraceJobAt(paidAt);
            }

            assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), paidAt))
                    .as("jobRan=%s", jobRan).isEqualTo(PaymentApplication.APPLIED);
            assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);
        }
    }

    @Test
    void paymentBeyondGraceEndPlusToleranceIsTerminalWhetherOrNotTheGraceJobRan() {
        for (boolean jobRan : new boolean[] {false, true}) {
            LateScenario s = pastDueIsolatedFromTheRealClock();
            Instant paidAt = s.graceEnd().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE).plus(Duration.ofMinutes(1));
            if (jobRan) {
                runGraceJobAt(s.graceEnd().plus(CANCEL_DELAY).plusSeconds(1));
            }

            assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), paidAt))
                    .as("jobRan=%s", jobRan).isEqualTo(PaymentApplication.TERMINAL);
            assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status())
                    .isEqualTo(jobRan ? SubscriptionStatus.CANCELLED : SubscriptionStatus.PAST_DUE);
            assertThat(eventsOf(SubscriptionActivated.class, s.subscription().id())).isEmpty();
        }
    }

    @Test
    void paymentAtExactlyGracePlusToleranceIsRefusedAndTheJobDoesNotCancelAtThatInstant() {
        // Semântica atual: aceita-se paidAt < grace+tolerância (estrito); cancela-se só com grace+tolerância < agora (estrito).
        LateScenario s = pastDueIsolatedFromTheRealClock();
        Instant boundary = s.graceEnd().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE);

        runGraceJobAt(boundary);
        assertThat(BillingCalendar.CANCEL_MARGIN).isPositive();
        assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);

        assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), boundary)).isEqualTo(PaymentApplication.TERMINAL);
        assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), boundary.minusMillis(1)))
                .isEqualTo(PaymentApplication.APPLIED);
    }

    @Test
    void aRealClockGraceJobRunningMidScenarioDoesNotChangeTheBoundaryOutcome() {
        LateScenario s = pastDueIsolatedFromTheRealClock();
        Instant boundary = s.graceEnd().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE);

        // O job agendado de produção corre com o relógio real (issue #41).
        NoUnsettledCharges.graceJob(repository, (ApplicationEventPublisher) events::add, TestDatabase.dataSource(), Clock.systemUTC()).run();

        assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), boundary)).isEqualTo(PaymentApplication.TERMINAL);
        assertThat(SubscriptionFixtures.confirm(lifecycle, s.subscription().id(), s.cycleStart(), boundary.minusMillis(1)))
                .isEqualTo(PaymentApplication.APPLIED);
    }

    @Test
    void graceJobDoesNotCancelBeforeTolerancePlusMarginAndCancelsJustAfterIt() {
        LateScenario s = pastDueIsolatedFromTheRealClock();

        runGraceJobAt(s.graceEnd().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE).plusSeconds(1));
        assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        runGraceJobAt(s.graceEnd().plus(CANCEL_DELAY));
        assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);

        runGraceJobAt(s.graceEnd().plus(CANCEL_DELAY).plusSeconds(1));
        assertThat(lifecycle.findById(s.subscription().id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
    }

    @Test
    void visibilityStillEndsAtGraceEndEvenThoughPaymentIsAcceptedUntilTheTolerance() {
        LateScenario s = pastDueWithElapsedGrace();

        assertThat(lifecycle.isVisibilityEligible(s.subscription().providerId())).isFalse();
    }

    // --- confirmPayment: ALREADY_APPLIED só quando o ciclo foi mesmo aplicado ---

    @Test
    void anOlderCycleOfAnAlreadyRenewedSubscriptionIsAlreadyApplied() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), Instant.now());
        SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, previousEnd.plusSeconds(60));

        assertThat(SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, previousEnd.plusSeconds(90)))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
        assertThat(SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd.minus(Duration.ofDays(31)), previousEnd.plusSeconds(90)))
                .isEqualTo(PaymentApplication.ALREADY_APPLIED);
    }

    @Test
    void aCycleThatDoesNotMatchTheSubscriptionIsRejectedInsteadOfBeingReportedAsApplied() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), Instant.now());

        assertThatThrownBy(() -> SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd.plus(Duration.ofDays(10)), Instant.now()))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("CYCLE_MISMATCH");
        Subscription unchanged = lifecycle.findById(active.id()).orElseThrow();
        assertThat(unchanged.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(unchanged.currentPeriodEnd()).isEqualTo(previousEnd);
    }

    // --- relógio injetado e preço acordado em falta ---

    @Test
    void chargeRequestedStampsTheEventWithTheInjectedClock() {
        Instant fixed = Instant.parse("2026-12-19T10:15:30Z");
        DefaultSubscriptionLifecycle clocked = new DefaultSubscriptionLifecycle(
                new JdbcSubscriptionPlanRepository(jdbc), repository, (ApplicationEventPublisher) events::add,
                Clock.fixed(fixed, ZoneOffset.UTC));
        Subscription subscription = pending(4500);

        clocked.chargeRequested(subscription.id(), null, fixed.plusSeconds(900));

        assertThat(eventsOf(SubscriptionChargeRequested.class, subscription.id()).getFirst().occurredAt()).isEqualTo(fixed);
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
        assertThatThrownBy(() -> SubscriptionFixtures.confirm(lifecycle, subscription.id(), Instant.now(), Instant.now()))
                .isInstanceOf(IllegalArgumentException.class);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void aPaymentForADifferentAmountThanTheAgreedPriceIsNeverApplied() {
        Subscription subscription = pending(4500);

        assertThat(lifecycle.confirmPayment(subscription.id(), null, Instant.now(), 4499L)).isEqualTo(PaymentApplication.AMOUNT_MISMATCH);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(eventsOf(SubscriptionActivated.class, subscription.id())).isEmpty();

        assertThat(lifecycle.confirmPayment(subscription.id(), null, Instant.now(), 4500L)).isEqualTo(PaymentApplication.APPLIED);
    }

    @Test
    void aRenewalForADifferentAmountThanTheAgreedPriceStaysPastDue() {
        Subscription active = activeWithPeriodEndedAgo(Duration.ofHours(1));
        ChargeTicket ticket = lifecycle.beginCharge(active.id(), Instant.now()).orElseThrow();

        assertThat(lifecycle.confirmPayment(active.id(), ticket.cycleStart(), Instant.now(), ticket.amountCents() + 1))
                .isEqualTo(PaymentApplication.AMOUNT_MISMATCH);
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
    }
}
