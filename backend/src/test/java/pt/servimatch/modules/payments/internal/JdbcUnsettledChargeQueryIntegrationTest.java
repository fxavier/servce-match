package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** A definição de "cobrança por resolver" (ADR-0018 D34), com estados alcançados pela reconciliação. */
class JdbcUnsettledChargeQueryIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();
    private final JdbcUnsettledChargeQuery query = new JdbcUnsettledChargeQuery(h.jdbc);

    @AfterEach
    void close() {
        h.close();
    }

    @Test
    void emptyInputReturnsEmptyWithoutQuerying() {
        assertThat(new JdbcUnsettledChargeQuery(null).subscriptionsWithUnsettledCharge(List.of(), Instant.now())).isEmpty();
    }

    @Test
    void aLivePushIsUnsettledEvenPastItsExpiryAndAFailedOneIsNot() {
        Subscription live = h.pending(4500);
        Subscription failed = h.pending(4500);
        h.charging.charge(live.id());
        ChargeRef failedRef = chargeAndFail(failed);
        h.clock.advance(Duration.ofDays(2));

        Set<java.util.UUID> held = query.subscriptionsWithUnsettledCharge(List.of(live.id(), failed.id()), h.clock.instant());

        assertThat(held).containsExactly(live.id());
        assertThat(h.payment(failedRef).status()).isEqualTo("FAILED");
    }

    @Test
    void aSucceededPaymentIsSettled() {
        Subscription paid = h.pending(4500);
        h.charging.charge(paid.id());
        ChargeRef ref = h.liveRefOf(paid.id());
        h.gateway.statusOf(ref, new ChargeStatus.Succeeded(h.clock.instant()));
        h.clock.advance(Duration.ofMinutes(3));
        h.reconciliation().reconcile();

        assertThat(query.subscriptionsWithUnsettledCharge(List.of(paid.id()), h.clock.instant())).isEmpty();
    }

    @Test
    void anErrorThrowsInsteadOfReturningAnEmptySet() {
        com.zaxxer.hikari.HikariDataSource broken = new com.zaxxer.hikari.HikariDataSource();
        broken.setDataSource(pt.servimatch.testsupport.TestDatabase.dataSource());
        broken.close();
        JdbcUnsettledChargeQuery failing = new JdbcUnsettledChargeQuery(org.springframework.jdbc.core.simple.JdbcClient.create(broken));

        assertThatThrownBy(() -> failing.subscriptionsWithUnsettledCharge(List.of(java.util.UUID.randomUUID()), Instant.now()))
                .isInstanceOf(RuntimeException.class);
    }

    private ChargeRef chargeAndFail(Subscription subscription) {
        h.charging.charge(subscription.id());
        ChargeRef ref = h.liveRefOf(subscription.id());
        h.gateway.statusOf(ref, new ChargeStatus.Failed("REJECTED"));
        h.clock.advance(Duration.ofMinutes(3));
        h.reconciliation().reconcile();
        return ref;
    }
}
