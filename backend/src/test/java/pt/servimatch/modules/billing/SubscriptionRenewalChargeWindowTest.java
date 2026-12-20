package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/** Regra D35: a janela de cobrança de renovação é {@code PAST_DUE} com {@code now < graceEndsAt}. */
class SubscriptionRenewalChargeWindowTest {

    private static final Instant NOW = Instant.parse("2026-12-20T10:00:00Z");

    private static Subscription with(SubscriptionStatus status, Instant graceEndsAt) {
        return new Subscription(UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(), status,
                NOW.minusSeconds(86_400), NOW.minusSeconds(3_600), false, NOW, NOW, 4500L, "MZN", null, graceEndsAt);
    }

    @Test
    void pastDueOneSecondBeforeGraceEndIsOpen() {
        assertThat(with(SubscriptionStatus.PAST_DUE, NOW.plusSeconds(1)).renewalChargeWindowOpen(NOW)).isTrue();
    }

    @Test
    void pastDueExactlyAtGraceEndIsClosed() {
        assertThat(with(SubscriptionStatus.PAST_DUE, NOW).renewalChargeWindowOpen(NOW)).isFalse();
    }

    @Test
    void pastDueAfterGraceEndIsClosed() {
        assertThat(with(SubscriptionStatus.PAST_DUE, NOW.minusSeconds(1)).renewalChargeWindowOpen(NOW)).isFalse();
    }

    @Test
    void pastDueWithoutGraceIsClosed() {
        assertThat(with(SubscriptionStatus.PAST_DUE, null).renewalChargeWindowOpen(NOW)).isFalse();
    }

    @Test
    void activeAndPendingAreClosedEvenWithAFutureGrace() {
        assertThat(with(SubscriptionStatus.ACTIVE, NOW.plusSeconds(60)).renewalChargeWindowOpen(NOW)).isFalse();
        assertThat(with(SubscriptionStatus.PENDING, NOW.plusSeconds(60)).renewalChargeWindowOpen(NOW)).isFalse();
    }
}
