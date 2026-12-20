package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/** O motivo da marcação (issue #22) é escrito pelos caminhos de produção do {@link ChargeOutcomeApplier}, não por INSERT. */
class PaymentReviewReasonPersistenceIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();

    @AfterEach
    void close() {
        h.close();
    }

    private ChargeRef pushFor(Subscription subscription) {
        h.charging.charge(subscription.id());
        return h.liveRefOf(subscription.id());
    }

    private String reason(ChargeRef ref) {
        return h.jdbc.sql("SELECT review_reason FROM payment WHERE transaction_id = :ref").param("ref", ref.value())
                .query(String.class).optional().orElse(null);
    }

    @Test
    void anUnflaggedPaymentHasNoReason() {
        ChargeRef ref = pushFor(h.pending(4500));
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).requiresManualReview()).isFalse();
        assertThat(reason(ref)).isNull();
    }

    @Test
    void aWrongAmountIsFlaggedAsAmountMismatch() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(reason(ref)).isEqualTo("AMOUNT_MISMATCH");
    }

    @Test
    void bothPaymentsOfADuplicatedCycleAreFlaggedAsDuplicatePayment() {
        Subscription subscription = h.pending(4500);
        ChargeRef first = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Expired());
        ChargeRef second = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Succeeded(h.clock.instant()));

        h.applier.apply(second, new ChargeStatus.Succeeded(h.clock.instant().plusSeconds(1)));

        assertThat(reason(first)).isEqualTo("DUPLICATE_PAYMENT");
        assertThat(reason(second)).isEqualTo("DUPLICATE_PAYMENT");
    }

    @Test
    void aStuckLivePushIsFlaggedAsStuckLivePush() {
        ChargeRef ref = pushFor(h.pending(4500));
        h.clock.advance(Duration.ofHours(3));

        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));

        assertThat(reason(ref)).isEqualTo("STUCK_LIVE_PUSH");
    }

    @Test
    void aStuckPushThatSettlesWithAWrongAmountIsReplacedByTheSettlementReason() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        assertThat(reason(ref)).isEqualTo("STUCK_LIVE_PUSH");
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(reason(ref)).isEqualTo("AMOUNT_MISMATCH");
    }

    @Test
    void aStuckPushThatSettlesCleanlyLosesItsFlagAndItsReason() {
        ChargeRef ref = pushFor(h.pending(4500));
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).requiresManualReview()).isFalse();
        assertThat(reason(ref)).isNull();
    }

    @Test
    void theFirstReasonWinsWhenAFlaggedPushIsFlaggedAgain() {
        ChargeRef ref = pushFor(h.pending(4500));
        assertThat(h.payments.flagForManualReview(ref, PaymentReviewReason.STUCK_LIVE_PUSH)).isTrue();

        assertThat(h.payments.flagForManualReview(ref, PaymentReviewReason.AMOUNT_MISMATCH)).isFalse();

        assertThat(reason(ref)).isEqualTo("STUCK_LIVE_PUSH");
    }

    @Test
    void aStuckPushAlreadyResolvedByAnAdminKeepsItsResolutionWhenItSettlesCleanly() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        UUID id = h.payment(ref).id();
        assertThat(h.payments.resolveReview(id, "NO_ACTION_NEEDED", "checked with the operator", "admin-sub", Instant.now())).isTrue();

        // Sem a guarda, limpar a marca violaria payment_review_resolution_consistency_check (V27) e a liquidação rebentava.
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(h.payment(ref).requiresManualReview()).as("a resolved row keeps its flag").isTrue();
        assertThat(reason(ref)).isEqualTo("STUCK_LIVE_PUSH");
        assertThat(h.payments.findAdminById(id).orElseThrow().reviewOutcome()).isEqualTo("NO_ACTION_NEEDED");
    }
}
