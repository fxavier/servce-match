package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.UnsettledChargeQuery;
import pt.servimatch.modules.billing.events.SubscriptionCancelled;
import pt.servimatch.modules.billing.internal.GraceExpiryJob;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;
import pt.servimatch.testsupport.SubscriptionFixtures;

import java.time.Duration;
import java.time.Instant;
import java.util.Collection;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * ADR-0018 D34: o {@code GraceExpiryJob} não cancela enquanto a reconciliação ainda pode mudar o desfecho do ciclo.
 * Tudo por caminhos de produção (renovação, reconciliação, receção de webhook); o relógio é controlado.
 */
class GraceCancellationGuardIntegrationTest {

    private static final Duration PAST_TOLERANCE_AND_MARGIN = BillingCalendar.LATE_PAYMENT_TOLERANCE
            .plus(BillingCalendar.CANCEL_MARGIN).plusMinutes(1);
    private static final Duration PAST_HOLD_LIMIT = BillingCalendar.LATE_PAYMENT_TOLERANCE
            .plus(BillingCalendar.CANCEL_HOLD_LIMIT).plusMinutes(1);

    private final PaymentsHarness h = new PaymentsHarness();
    private final ReconciliationJob reconciliation = h.reconciliation();
    private final GraceExpiryJob job = jobWith(new JdbcUnsettledChargeQuery(h.jdbc));

    @AfterEach
    void close() {
        h.close();
    }

    private GraceExpiryJob jobWith(UnsettledChargeQuery query) {
        return new GraceExpiryJob(h.subscriptionRepository, (ApplicationEventPublisher) h.events::add, query,
                new DataSourceTransactionManager(h.dataSource), h.clock);
    }

    /** ACTIVE com o período a começar em {@code paidAt}, pelo caminho de produção da confirmação. */
    private Subscription activePaidAt(Instant paidAt) {
        Subscription subscription = h.pending(4500);
        SubscriptionFixtures.confirm(h.lifecycle, subscription.id(), null, paidAt);
        h.events.clear();
        return h.reload(subscription.id());
    }

    private static final Instant PAID_AT = Instant.parse("2026-03-10T08:00:00Z");

    private Instant graceEnd(Subscription subscription) {
        return subscription.currentPeriodEnd().plus(BillingCalendar.GRACE);
    }

    /** Renovação conduzida: um minuto antes do fim da graça sai o push, a subscrição fica {@code PAST_DUE} e o push vivo. */
    private ChargeRef renewalPushOneMinuteBeforeGraceEnds(Subscription active) {
        h.clock.set(graceEnd(active).minusSeconds(60));
        h.charging.charge(active.id());
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        return h.liveRefOf(active.id());
    }

    private long cancelledEventsOf(UUID subscriptionId) {
        return h.eventsOf(SubscriptionCancelled.class).stream().filter(e -> e.subscriptionId().equals(subscriptionId)).count();
    }

    @Test
    void aLivePushWithoutAnyWebhookHoldsTheCancellation() {
        Subscription active = activePaidAt(PAID_AT);
        renewalPushOneMinuteBeforeGraceEnds(active);
        h.clock.set(graceEnd(active).plus(PAST_TOLERANCE_AND_MARGIN));

        job.run();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(cancelledEventsOf(active.id())).isZero();
    }

    @Test
    void thenReconciliationFindsItPaidAndTheJobHasNothingLeftToCancel() {
        Subscription active = activePaidAt(PAID_AT);
        ChargeRef ref = renewalPushOneMinuteBeforeGraceEnds(active);
        h.clock.set(graceEnd(active).plus(PAST_TOLERANCE_AND_MARGIN));
        job.run();
        h.gateway.statusOf(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        reconciliation.reconcile();
        job.run();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(cancelledEventsOf(active.id())).isZero();
    }

    @Test
    void orReconciliationFindsItFailedAndTheNextRunCancelsExactlyOnce() {
        Subscription active = activePaidAt(PAID_AT);
        ChargeRef ref = renewalPushOneMinuteBeforeGraceEnds(active);
        h.clock.set(graceEnd(active).plus(PAST_TOLERANCE_AND_MARGIN));
        job.run();
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        h.gateway.statusOf(ref, new ChargeStatus.Failed("REJECTED"));
        reconciliation.reconcile();
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);

        job.run();
        job.run();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelledEventsOf(active.id())).isEqualTo(1);
    }

    @Test
    void anExpiredPushWhoseVerifiedSuccessFailedToApplyHoldsUntilReprocessingActivates() {
        // Alinhado com o relógio real: received_at é now() da base de dados e a reconciliação só retoma eventos com mais de 2 min.
        Subscription active = activePaidAt(Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).minusDays(3).toInstant());
        ChargeRef ref = renewalPushOneMinuteBeforeGraceEnds(active);
        h.clock.set(graceEnd(active).plus(BillingCalendar.LATE_PAYMENT_TOLERANCE).plus(DefaultSubscriptionCharging.EXPIRY_SLACK).plusSeconds(1));
        reconciliation.reconcile();
        assertThat(h.payment(ref).status()).isEqualTo("EXPIRED");

        AtomicBoolean failedOnce = new AtomicBoolean();
        ChargeOutcomeApplier failsOnce = new ChargeOutcomeApplier(h.payments, h.lifecycle, h.clock) {
            @Override
            public void apply(ChargeRef r, ChargeStatus status) {
                if (failedOnce.compareAndSet(false, true)) {
                    throw new IllegalStateException("injected");
                }
                super.apply(r, status);
            }
        };
        h.gateway.willReceive(new Inbound.Verified(UUID.randomUUID().toString(), Optional.of(ref),
                new ChargeStatus.Succeeded(h.clock.instant()), h.clock.instant(), "payment.success"));
        new WebhookIngestService(java.util.Map.of("imaliway", h.gateway), h.eventRepository, h.payments, failsOnce,
                new com.fasterxml.jackson.databind.ObjectMapper()).ingest("imaliway", "{}".getBytes(), java.util.Map.of());
        assertThat(failedOnce).isTrue();

        h.clock.set(graceEnd(active).plus(PAST_TOLERANCE_AND_MARGIN));
        job.run();
        assertThat(h.payment(ref).status()).isEqualTo("EXPIRED");
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);

        Instant reconcilable = Instant.now().plus(Duration.ofMinutes(5));
        if (h.clock.instant().isBefore(reconcilable)) {
            h.clock.set(reconcilable);
        }
        reconciliation.reconcile();
        job.run();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(cancelledEventsOf(active.id())).isZero();
    }

    @Test
    void pastTheHoldLimitTheCancellationIsForcedAndALaterPaymentIsTerminal() {
        Subscription active = activePaidAt(PAID_AT);
        ChargeRef ref = renewalPushOneMinuteBeforeGraceEnds(active);
        h.gateway.statusOf(ref, new ChargeStatus.Unreachable("transport"));
        h.clock.set(graceEnd(active).plus(PAST_HOLD_LIMIT));

        job.run();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelledEventsOf(active.id())).isEqualTo(1);
        assertThat(h.payment(ref).requiresManualReview()).isFalse();

        h.gateway.statusOf(ref, new ChargeStatus.Succeeded(h.clock.instant()));
        reconciliation.reconcile();

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(h.payment(ref).requiresManualReview()).isTrue();
    }

    @Test
    void whenTheGuardIsUnavailableGuardedCandidatesStayAndForcedOnesAreCancelledWithoutThrowing() {
        Subscription forced = activePaidAt(PAID_AT.minus(Duration.ofDays(2)));
        Subscription guarded = activePaidAt(PAID_AT);
        renewalPushOneMinuteBeforeGraceEnds(forced);
        renewalPushOneMinuteBeforeGraceEnds(guarded);
        h.clock.set(graceEnd(guarded).plus(PAST_TOLERANCE_AND_MARGIN));
        assertThat(graceEnd(forced).plus(PAST_HOLD_LIMIT)).isBefore(h.clock.instant());
        GraceExpiryJob unguarded = jobWith(new UnsettledChargeQuery() {
            @Override
            public Set<UUID> subscriptionsWithUnsettledCharge(Collection<UUID> ids, Instant now) {
                throw new IllegalStateException("database unavailable");
            }
        });

        unguarded.run();

        assertThat(h.reload(guarded.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(h.reload(forced.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(cancelledEventsOf(forced.id())).isEqualTo(1);
    }

    @Test
    void theHoldLimitOutlastsEveryMechanismThatClosesALivePush() {
        assertThat(ChargeOutcomeApplier.STUCK_AFTER_EXPIRY.plus(DefaultSubscriptionCharging.EXPIRY_SLACK))
                .isLessThan(BillingCalendar.CANCEL_HOLD_LIMIT);
    }
}
