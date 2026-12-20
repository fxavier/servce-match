package pt.servimatch.modules.payments.internal;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionChargeRequested;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.modules.payments.ChargeOutcome;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import static org.assertj.core.api.Assertions.assertThat;

/** {@code SubscriptionCharging.charge}: persistir antes de chamar, um push vivo por ciclo, preço acordado (ADR-0018 D8/D12). */
class SubscriptionChargingIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();

    @AfterEach
    void close() {
        h.close();
    }

    @Test
    void initialCheckoutSendsOnePushAndPublishesTheEventWithoutThePayerNumber() {
        Subscription subscription = h.pending(4500);

        ChargeOutcome outcome = h.charging.charge(subscription.id());

        assertThat(outcome).isEqualTo(ChargeOutcome.PUSH_SENT);
        ChargeRef ref = h.liveRefOf(subscription.id());
        JdbcPaymentRepository.PaymentRow row = h.payment(ref);
        assertThat(row.status()).isEqualTo("PENDING");
        assertThat(row.cycleStart()).isNull();
        assertThat(row.amountCents()).isEqualTo(4500);
        assertThat(row.currency()).isEqualTo("MZN");
        assertThat(row.expiresAt()).isEqualTo(h.clock.instant().plus(BillingCalendar.LATE_PAYMENT_TOLERANCE));
        assertThat(h.gateway.lastCharge().ref()).isEqualTo(ref);
        assertThat(h.gateway.lastCharge().payer()).isEqualTo(PaymentsHarness.PAYER.msisdn());
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
        List<SubscriptionChargeRequested> requested = h.eventsOf(SubscriptionChargeRequested.class);
        assertThat(requested).hasSize(1);
        assertThat(requested.getFirst().toString()).doesNotContain("840000012");
        assertThat(requested.getFirst().occurredAt()).isEqualTo(h.clock.instant());
    }

    @Test
    void theRowIsPersistedAsSubmittingBeforeTheGatewayIsCalledAndOutsideAnyTransaction() {
        Subscription subscription = h.pending(4500);
        List<String> observed = new ArrayList<>();
        h.gateway.beforeResponding(charge -> {
            observed.add(h.payment(charge.ref()).status());
            observed.add("tx=" + TransactionSynchronizationManager.isActualTransactionActive());
        });

        h.charging.charge(subscription.id());

        assertThat(observed).containsExactly("SUBMITTING", "tx=false");
    }

    @Test
    void aSecondChargeForTheSameCycleIsAlreadyPendingAndNeverCallsTheGateway() {
        Subscription subscription = h.pending(4500);
        h.charging.charge(subscription.id());

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.ALREADY_PENDING);

        assertThat(h.gateway.charges).hasSize(1);
        assertThat(h.paymentStatuses(subscription.id())).containsExactly("PENDING");
    }

    @Test
    void twoConcurrentChargesSendExactlyOnePush() throws Exception {
        Subscription subscription = h.pending(4500);
        ExecutorService pool = Executors.newFixedThreadPool(2);
        try {
            CountDownLatch go = new CountDownLatch(1);
            List<Future<ChargeOutcome>> results = new ArrayList<>();
            for (int i = 0; i < 2; i++) {
                results.add(pool.submit(() -> {
                    go.await();
                    return h.charging.charge(subscription.id());
                }));
            }
            go.countDown();
            assertThat(List.of(results.get(0).get(), results.get(1).get()))
                    .containsExactlyInAnyOrder(ChargeOutcome.PUSH_SENT, ChargeOutcome.ALREADY_PENDING);
        } finally {
            pool.shutdownNow();
        }
        assertThat(h.gateway.charges).hasSize(1);
    }

    @Test
    void aRejectedFirstChargeLeavesTheSubscriptionPendingNeverPastDueAndCanBeRetried() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Failed("INSUFFICIENT_BALANCE"));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PAYER_REJECTED);

        Subscription after = h.reload(subscription.id());
        assertThat(after.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(after.graceEndsAt()).isNull();
        assertThat(h.eventsOf(SubscriptionPastDue.class)).isEmpty();
        assertThat(h.eventsOf(SubscriptionChargeRequested.class)).isEmpty();
        assertThat(h.paymentStatuses(subscription.id())).containsExactly("FAILED");
        h.clock.advance(Duration.ofMinutes(11)); // pausa depois de uma recusa (M1)
        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);
    }

    @Test
    void anUnreachableGatewayLeavesTheRowSubmittingAndReportsAnUnknownOutcome() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Unreachable("transport"));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.OUTCOME_UNKNOWN);

        assertThat(h.paymentStatuses(subscription.id())).containsExactly("SUBMITTING");
        assertThat(h.eventsOf(SubscriptionChargeRequested.class)).isEmpty();
        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.ALREADY_PENDING);
    }

    @Test
    void anUnexpectedGatewayExceptionNeverEscapesAndKeepsTheReference() {
        Subscription subscription = h.pending(4500);
        h.gateway.willThrow(new IllegalStateException("boom with +258840000012 inside"));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.OUTCOME_UNKNOWN);

        assertThat(h.paymentStatuses(subscription.id())).containsExactly("SUBMITTING");
    }

    @Test
    void anImmediateSuccessAppliesThroughTheSameApplier() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.paymentStatuses(subscription.id())).containsExactly("SUCCEEDED");
        assertThat(h.eventsOf(SubscriptionActivated.class)).hasSize(1);
    }

    @Test
    void renewalMovesToPastDueWithGraceAndPushesTheAgreedPriceEvenForADeactivatedPlan() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        // Escrita direta no plano: o escritor de produção do preço/estado do plano chega com o plano 004c.
        h.jdbc.sql("UPDATE subscription_plan SET price_amount_cents = 99900, active = false WHERE id = :id")
                .param("id", active.planId()).update();

        assertThat(h.charging.charge(active.id())).isEqualTo(ChargeOutcome.PUSH_SENT);

        Subscription pastDue = h.reload(active.id());
        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.graceEndsAt()).isEqualTo(previousEnd.plus(BillingCalendar.GRACE));
        assertThat(h.gateway.lastCharge().amountCents()).isEqualTo(4500);
        JdbcPaymentRepository.PaymentRow row = h.payment(h.gateway.lastCharge().ref());
        assertThat(row.cycleStart()).isEqualTo(previousEnd);
        assertThat(h.eventsOf(SubscriptionPastDue.class)).hasSize(1);
        assertThat(h.eventsOf(SubscriptionChargeRequested.class).getFirst().cycleStart()).isEqualTo(previousEnd);
    }

    @Test
    void nothingToChargeWhenActiveInsideThePeriodOrTerminal() {
        Subscription active = h.pending(4500);
        SubscriptionFixtures.confirm(h.lifecycle, active.id(), null, h.clock.instant());

        assertThat(h.charging.charge(active.id())).isEqualTo(ChargeOutcome.NOT_CHARGEABLE);
        assertThat(h.charging.charge(java.util.UUID.randomUUID())).isEqualTo(ChargeOutcome.NOT_CHARGEABLE);
        assertThat(h.gateway.charges).isEmpty();
    }

    @Test
    void anExpiredLivePushIsSettledSoPayNowWorksWithoutWaitingForReconciliation() {
        Subscription subscription = h.pending(4500);
        h.charging.charge(subscription.id());
        ChargeRef first = h.liveRefOf(subscription.id());
        h.clock.advance(BillingCalendar.LATE_PAYMENT_TOLERANCE.plus(DefaultSubscriptionCharging.EXPIRY_SLACK).plusSeconds(1));
        h.gateway.statusOf(first, new ChargeStatus.Pending());

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);

        assertThat(h.payment(first).status()).isEqualTo("EXPIRED");
        assertThat(h.gateway.charges).hasSize(2);
    }

    @Test
    void anExpiredPushThatTheGatewayCannotConfirmStaysLiveInsteadOfRisking2Charges() {
        Subscription subscription = h.pending(4500);
        h.charging.charge(subscription.id());
        ChargeRef first = h.liveRefOf(subscription.id());
        h.clock.advance(Duration.ofHours(1));
        h.gateway.statusOf(first, new ChargeStatus.Unreachable("transport"));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.ALREADY_PENDING);

        assertThat(h.payment(first).status()).isEqualTo("PENDING");
        assertThat(h.gateway.charges).hasSize(1);
    }

    @Test
    void anExpiredPushThatActuallySucceededActivatesInsteadOfSendingASecondPush() {
        Subscription subscription = h.pending(4500);
        h.charging.charge(subscription.id());
        ChargeRef first = h.liveRefOf(subscription.id());
        h.clock.advance(Duration.ofHours(1));
        h.gateway.statusOf(first, new ChargeStatus.Succeeded(h.clock.instant()));

        h.charging.charge(subscription.id());

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.gateway.charges).hasSize(1);
    }

    @Test
    void thePushTtlIsCappedAtTheLatePaymentTolerance() {
        assertThat(PaymentsProperties.of(Duration.ofHours(2)).pushTtl()).isEqualTo(BillingCalendar.LATE_PAYMENT_TOLERANCE);
        assertThat(PaymentsProperties.of(Duration.ofMinutes(5)).pushTtl()).isEqualTo(Duration.ofMinutes(5));
        assertThat(PaymentsProperties.of(null).pushTtl()).isEqualTo(BillingCalendar.LATE_PAYMENT_TOLERANCE);
    }

    @Test
    void theFourthPushInAnHourIsThrottledWithoutCallingTheGatewayAndFreesUpAfterTheWait() {
        Subscription subscription = h.pending(4500);
        for (int i = 0; i < 3; i++) {
            assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);
            h.applier.apply(h.liveRefOf(subscription.id()), new ChargeStatus.Expired());
            h.clock.advance(Duration.ofMinutes(1));
        }
        int sent = h.gateway.charges.size();

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.THROTTLED);

        assertThat(h.gateway.charges).hasSize(sent);
        assertThat(h.charging.retryAfter(subscription.id())).isPresent();
        h.clock.advance(h.charging.retryAfter(subscription.id()).orElseThrow().plusSeconds(1));
        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);
    }

    @Test
    void aRejectedPushImposesATenMinuteCooldownBeforeTheNextOne() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Failed("INSUFFICIENT_BALANCE"));
        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PAYER_REJECTED);

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.THROTTLED);
        h.clock.advance(Duration.ofMinutes(10).plusSeconds(1));

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.PUSH_SENT);
    }

    @Test
    void aLivePushIsStillReportedAsAlreadyPendingNotThrottled() {
        Subscription subscription = h.pending(4500);
        for (int i = 0; i < 2; i++) {
            h.charging.charge(subscription.id());
            h.applier.apply(h.liveRefOf(subscription.id()), new ChargeStatus.Expired());
        }
        h.charging.charge(subscription.id());

        assertThat(h.charging.charge(subscription.id())).isEqualTo(ChargeOutcome.ALREADY_PENDING);
        assertThat(h.charging.hasLivePush(subscription.id())).isTrue();
    }

    @Test
    void aThrottledRenewalPushIsLoggedAsAWarningWithoutThePayerNumber() {
        ch.qos.logback.classic.Logger logger = (ch.qos.logback.classic.Logger) org.slf4j.LoggerFactory.getLogger(DefaultSubscriptionCharging.class);
        ch.qos.logback.core.read.ListAppender<ch.qos.logback.classic.spi.ILoggingEvent> appender = new ch.qos.logback.core.read.ListAppender<>();
        appender.start();
        logger.addAppender(appender);
        try {
            Subscription active = h.activeEndedAgo(Duration.ofHours(1));
            h.gateway.willRespond(new ChargeStatus.Failed("INSUFFICIENT_BALANCE"));
            assertThat(h.charging.charge(active.id())).isEqualTo(ChargeOutcome.PAYER_REJECTED);

            assertThat(h.charging.charge(active.id())).isEqualTo(ChargeOutcome.THROTTLED);

            assertThat(appender.list).anyMatch(e -> e.getLevel() == ch.qos.logback.classic.Level.WARN
                    && e.getFormattedMessage().contains("Renewal push throttled")
                    && e.getFormattedMessage().contains(active.id().toString())
                    && !e.getFormattedMessage().contains("840000012"));
        } finally {
            logger.detachAppender(appender);
        }
    }
}
