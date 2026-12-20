package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.time.Duration;

import static org.assertj.core.api.Assertions.assertThat;

/** "Webhooks perdem-se": a reconciliação corrige a divergência sem nenhum webhook (skill payment-webhook-hardening). */
class ReconciliationJobIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();
    private final ReconciliationJob job = h.reconciliation();

    @AfterEach
    void close() {
        h.close();
    }

    private ChargeRef push(Subscription subscription) {
        h.charging.charge(subscription.id());
        return h.liveRefOf(subscription.id());
    }

    @Test
    void aLivePushThatTheGatewayAlreadyPaidIsAppliedWithoutAnyWebhook() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        h.gateway.statusOf(ref, new ChargeStatus.Succeeded(h.clock.instant()));
        h.clock.advance(Duration.ofMinutes(3));

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
        job.reconcile();

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
    }

    @Test
    void aRecentLivePushIsNotPolledYet() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        h.clock.advance(Duration.ofSeconds(30));

        job.reconcile();

        assertThat(h.gateway.statusCalls).doesNotContain(ref);
    }

    @Test
    void aFailedAtTheGatewayFailsThePaymentAndLeavesTheSubscription() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        h.gateway.statusOf(ref, new ChargeStatus.Failed("REJECTED"));
        h.clock.advance(Duration.ofMinutes(3));

        job.reconcile();

        assertThat(h.payment(ref).status()).isEqualTo("FAILED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void pastExpiryAPushStillPendingAtTheGatewayBecomesExpired() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        h.clock.advance(Duration.ofMinutes(15).plus(DefaultSubscriptionCharging.EXPIRY_SLACK).plusSeconds(1));

        job.reconcile();

        assertThat(h.payment(ref).status()).isEqualTo("EXPIRED");
    }

    @Test
    void pastExpiryAnUnreachableGatewayDoesNotCloseThePush() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        h.gateway.statusOf(ref, new ChargeStatus.Unreachable("transport"));
        h.clock.advance(Duration.ofHours(1));

        job.reconcile();

        assertThat(h.payment(ref).status()).isEqualTo("PENDING");
    }

    @Test
    void aSubmittingRowTheGatewayNeverHeardOfFailsAfterTenMinutes() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Unreachable("transport"));
        h.charging.charge(subscription.id());
        ChargeRef ref = h.liveRefOf(subscription.id());
        h.gateway.statusOf(ref, new ChargeStatus.NotFound());
        h.clock.advance(Duration.ofMinutes(11));

        job.reconcile();

        assertThat(h.payment(ref).status()).isNotEqualTo("SUBMITTING");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void oneFailingStatusCallDoesNotStopTheRestOfTheBatch() {
        Subscription broken = h.pending(4500);
        Subscription healthy = h.pending(4500);
        ChargeRef brokenRef = push(broken);
        ChargeRef healthyRef = push(healthy);
        h.gateway.statusThrows(brokenRef, new IllegalStateException("boom"));
        h.gateway.statusOf(healthyRef, new ChargeStatus.Succeeded(h.clock.instant()));
        h.clock.advance(Duration.ofMinutes(3));

        job.reconcile();

        assertThat(h.reload(healthy.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.reload(broken.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }
}
