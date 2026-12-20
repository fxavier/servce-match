package pt.servimatch.modules.payments.internal;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.payments.ChargeOutcome;

import java.time.Duration;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/** O job de renovação conduz o push (ADR-0018 D4): nunca marca {@code PAST_DUE} por si, nunca sem graça. */
class SubscriptionPeriodEndJobIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();
    private final SubscriptionPeriodEndJob job = new SubscriptionPeriodEndJob(h.lifecycle, h.charging, h.clock);

    @BeforeEach
    void isolate() {
        h.parkOtherSubscriptionsDueForRenewal();
    }

    @AfterEach
    void close() {
        h.close();
    }

    @Test
    void dueSubscriptionsGetOnePushAndPastDueWithGraceAnchoredAtThePreviousEnd() {
        Subscription due = h.activeEndedAgo(Duration.ofHours(1));
        Subscription inPeriod = h.pending(4500);
        SubscriptionFixtures.confirm(h.lifecycle, inPeriod.id(), null, h.clock.instant());

        Map<ChargeOutcome, Integer> counts = job.sweepPeriodEnds();

        assertThat(counts).containsEntry(ChargeOutcome.PUSH_SENT, 1);
        Subscription renewing = h.reload(due.id());
        assertThat(renewing.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(renewing.graceEndsAt()).isEqualTo(due.currentPeriodEnd().plus(BillingCalendar.GRACE));
        assertThat(h.gateway.charges).hasSize(1);
        assertThat(h.reload(inPeriod.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.gateway.charges.getFirst().amountCents()).isEqualTo(4500);
    }

    @Test
    void aDeclaredNonRenewalGetsNoPush() {
        Subscription declared = h.activeEndedAgo(Duration.ofHours(1));
        h.lifecycle.declareNonRenewal(declared.id());

        job.sweepPeriodEnds();

        assertThat(h.gateway.charges).isEmpty();
        assertThat(h.reload(declared.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void runningTwiceNeverSendsASecondPushForTheSameCycle() {
        Subscription due = h.activeEndedAgo(Duration.ofHours(1));

        job.sweepPeriodEnds();
        job.sweepPeriodEnds();

        assertThat(h.gateway.charges).hasSize(1);
        assertThat(h.paymentStatuses(due.id())).hasSize(1);
    }

    @Test
    void aFailureOnOneSubscriptionDoesNotStopTheOthers() {
        Subscription first = h.activeEndedAgo(Duration.ofHours(2));
        Subscription second = h.activeEndedAgo(Duration.ofHours(1));
        UUID poisoned = first.id();
        SubscriptionPeriodEndJob guarded = new SubscriptionPeriodEndJob(h.lifecycle, new pt.servimatch.modules.payments.SubscriptionCharging() {
            @Override
            public pt.servimatch.modules.payments.ChargeOutcome charge(java.util.UUID id) {
                if (id.equals(poisoned)) {
                    throw new IllegalStateException("boom");
                }
                return h.charging.charge(id);
            }

            @Override
            public java.util.Optional<java.time.Duration> retryAfter(java.util.UUID id) {
                return h.charging.retryAfter(id);
            }

            @Override
            public boolean hasLivePush(java.util.UUID id) {
                return h.charging.hasLivePush(id);
            }
        }, h.clock);

        guarded.sweepPeriodEnds();

        assertThat(h.reload(second.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(h.reload(first.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }
}
