package pt.servimatch.modules.payments.internal;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.events.SubscriptionPastDue;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/** O único aplicador de desfechos: ordem não garantida, repetição, estado terminal e dinheiro duplicado. */
class ChargeOutcomeApplierIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();

    @AfterEach
    void close() {
        h.close();
    }

    private ChargeRef pushFor(Subscription subscription) {
        h.charging.charge(subscription.id());
        return h.liveRefOf(subscription.id());
    }

    private boolean flagged(ChargeRef ref) {
        return h.payment(ref).requiresManualReview();
    }

    @Test
    void successActivatesFromThePaymentTimeAndRepeatedSuccessHasNoSecondEffect() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        Instant paidAt = h.clock.instant().plusSeconds(30);

        h.applier.apply(ref, new ChargeStatus.Succeeded(paidAt));
        h.applier.apply(ref, new ChargeStatus.Succeeded(paidAt.plusSeconds(5)));

        Subscription active = h.reload(subscription.id());
        assertThat(active.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(active.currentPeriodStart()).isEqualTo(paidAt);
        assertThat(active.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(paidAt, "MONTHLY"));
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(flagged(ref)).isFalse();
        assertThat(h.eventsOf(SubscriptionActivated.class)).hasSize(1);
    }

    @Test
    void aLateFailedNeverRegressesASucceededPaymentAndALatePendingNeverReopensIt() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        h.applier.apply(ref, new ChargeStatus.Failed("REJECTED"));
        h.applier.apply(ref, new ChargeStatus.Pending());
        h.applier.apply(ref, new ChargeStatus.Expired());

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void successAfterAFailedEventIsStillMoneyReceivedAndActivates() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.applier.apply(ref, new ChargeStatus.Failed("REJECTED"));
        h.applier.apply(ref, new ChargeStatus.Expired());

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void failureOfARenewalKeepsPastDueInsideGraceAndNeverCancels() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);

        h.applier.apply(ref, new ChargeStatus.Failed("INSUFFICIENT_BALANCE"));

        Subscription after = h.reload(active.id());
        assertThat(after.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(after.graceEndsAt()).isNotNull();
        assertThat(h.payment(ref).status()).isEqualTo("FAILED");
    }

    @Test
    void renewalSuccessInsideGraceActivatesWithTheAnchoredPeriod() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        ChargeRef ref = pushFor(active);

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant().plus(Duration.ofDays(1))));

        Subscription renewed = h.reload(active.id());
        assertThat(renewed.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(renewed.currentPeriodStart()).isEqualTo(previousEnd);
        assertThat(renewed.currentPeriodEnd()).isEqualTo(BillingCalendar.addInterval(previousEnd, "MONTHLY"));
        assertThat(renewed.graceEndsAt()).isNull();
        assertThat(flagged(ref)).isFalse();
    }

    @Test
    void successAfterTheSubscriptionWasCancelledIsRecordedFlaggedAndDoesNotReactivate() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.lifecycle.declareNonRenewal(active.id());
        new pt.servimatch.modules.billing.internal.NonRenewalPeriodEndJob(h.subscriptionRepository,
                (org.springframework.context.ApplicationEventPublisher) h.events::add, h.clock).run();
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        h.events.clear();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(flagged(ref)).isTrue();
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(h.eventsOf(SubscriptionActivated.class)).isEmpty();
    }

    // Um push enviado depois de grace+tolerância não existe: beginCharge recusa-o (NOT_CHARGEABLE). O TERMINAL
    // por D28 é exercido em SubscriptionRenewalCycleTest; aqui, o terminal por cancelamento acima.

    @Test
    void aPushSentInsideGraceIsAppliedEvenWhenObservedAfterGracePlusTolerance() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        Instant graceEnd = active.currentPeriodEnd().plus(BillingCalendar.GRACE);
        h.clock.advance(Duration.between(h.clock.instant(), graceEnd.minus(Duration.ofMinutes(1))));
        ChargeRef ref = pushFor(active);
        Instant observed = graceEnd.plus(BillingCalendar.LATE_PAYMENT_TOLERANCE).plus(Duration.ofMinutes(5));

        h.applier.apply(ref, new ChargeStatus.Succeeded(observed));

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(flagged(ref)).isFalse();
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
    }

    @Test
    void aPushApprovedInsideTheWindowSurvivesTheGraceJobAndIsAppliedAfterRecovery() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        Instant graceEnd = active.currentPeriodEnd().plus(BillingCalendar.GRACE);
        h.clock.advance(Duration.between(h.clock.instant(), graceEnd.minus(Duration.ofMinutes(1))));
        ChargeRef ref = pushFor(active);

        // Webhook perdido: o job corre depois de grace+tolerância e NÃO pode cancelar (D30); a reconciliação recupera depois.
        h.clock.advance(Duration.between(h.clock.instant(), graceEnd.plus(BillingCalendar.LATE_PAYMENT_TOLERANCE).plusSeconds(1)));
        pt.servimatch.modules.billing.NoUnsettledCharges.graceJob(h.subscriptionRepository,
                (org.springframework.context.ApplicationEventPublisher) h.events::add, h.dataSource, h.clock).run();
        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        h.applier.apply(ref, new ChargeStatus.Succeeded(graceEnd.plus(Duration.ofMinutes(13))));

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(flagged(ref)).isFalse();
    }

    @Test
    void aFirstPaymentObservedAfterExpiryStartsThePeriodAtTheExpiryInstant() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        Instant expiresAt = h.payment(ref).expiresAt();

        h.applier.apply(ref, new ChargeStatus.Succeeded(expiresAt.plus(Duration.ofMinutes(40))));

        assertThat(h.reload(subscription.id()).currentPeriodStart()).isEqualTo(expiresAt);
    }

    @Test
    void aNonLiveRowReportedUnreachableLongAfterExpiryIsNeverFlaggedAndALiveOneIsFlaggedOnce() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.applier.apply(ref, new ChargeStatus.Failed("REJECTED"));
        h.clock.advance(Duration.ofHours(3));

        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));

        assertThat(flagged(ref)).isFalse();

        ChargeRef live = pushFor(subscription);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(live, new ChargeStatus.Unreachable("transport"));
        assertThat(h.payments.flagForManualReview(live, PaymentReviewReason.STUCK_LIVE_PUSH)).as("already flagged, second flag is a no-op").isFalse();
        assertThat(flagged(live)).isTrue();
    }

    @Test
    void twoSucceededPaymentsOfOneCycleAreBothFlaggedSoOperationsSeesThePair() {
        Subscription subscription = h.pending(4500);
        ChargeRef first = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Expired());
        ChargeRef second = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Succeeded(h.clock.instant()));
        assertThat(h.payments.countSucceededForCycle(subscription.id(), null)).isEqualTo(1);
        assertThat(flagged(first)).isFalse();

        h.applier.apply(second, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payments.countSucceededForCycle(subscription.id(), null)).isEqualTo(2);
        assertThat(flagged(second)).isTrue();
        assertThat(flagged(first)).isTrue();
    }

    @Test
    void flaggedStuckPushesAreDeprioritisedButStillReconciledAndAppliedWhenTheGatewaySucceeds() {
        java.util.List<ChargeRef> stuck = new java.util.ArrayList<>();
        java.util.List<Subscription> stuckSubscriptions = new java.util.ArrayList<>();
        for (int i = 0; i < 3; i++) {
            Subscription subscription = h.pending(4500);
            ChargeRef ref = pushFor(subscription);
            h.payments.flagForManualReview(ref, PaymentReviewReason.STUCK_LIVE_PUSH);
            stuck.add(ref);
            stuckSubscriptions.add(subscription);
        }
        h.clock.advance(Duration.ofMinutes(1));
        ChargeRef fresh = pushFor(h.pending(4500));
        h.clock.advance(Duration.ofHours(3));
        Instant cutoff = h.clock.instant();

        // Dentro de um lote de 1, o fresco vem à frente dos assinalados, que são mais antigos.
        assertThat(h.payments.findLiveOlderThan(cutoff, 1)).containsExactly(fresh);
        assertThat(h.payments.findExpiredLive(cutoff, 1)).containsExactly(fresh);
        // Mas os assinalados não são excluídos: continuam no universo reconciliável.
        assertThat(h.payments.findLiveOlderThan(cutoff, 10)).containsAll(stuck).startsWith(fresh);
        assertThat(h.payments.findExpiredLive(cutoff, 10)).containsAll(stuck).startsWith(fresh);

        // Auto-cura: o gateway volta e diz que o push preso foi pago; aplica-se e a subscrição ativa.
        h.applier.apply(stuck.getFirst(), new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(stuck.getFirst()).status()).isEqualTo("SUCCEEDED");
        assertThat(h.reload(stuckSubscriptions.getFirst().id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void reapplyingSuccessAfterBillingAlreadyConfirmedTheSameRefIsNotADuplicate() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        // Recuperação: confirmPayment confirmou mas markSucceeded falhou; a reconciliação volta a aplicar.
        SubscriptionFixtures.confirm(h.lifecycle, subscription.id(), null, h.clock.instant());
        assertThat(h.payment(ref).status()).isEqualTo("PENDING");

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(flagged(ref)).isFalse();
    }

    @Test
    void aLivePushStuckUnreachableLongAfterExpiryIsFlaggedButNotBefore() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);

        h.clock.advance(Duration.ofMinutes(15).plus(ChargeOutcomeApplier.STUCK_AFTER_EXPIRY).minusSeconds(60));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        assertThat(flagged(ref)).isFalse();

        h.clock.advance(Duration.ofMinutes(2));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));

        assertThat(flagged(ref)).isTrue();
        assertThat(h.payment(ref).status()).isEqualTo("PENDING");
    }

    @Test
    void aStuckFlaggedPushThatLaterSettlesAsSucceededHasItsFlagCleared() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        assertThat(flagged(ref)).as("stuck push is flagged").isTrue();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(flagged(ref)).as("resolved, no longer for operations").isFalse();
    }

    @Test
    void aLateStuckFlagOnAnAlreadySettledPaymentIsANoOp() {
        // Corrida: a reconciliação leu o push vivo (Unreachable) e, entretanto, o webhook liquidou-o.
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.payments.flagForManualReview(ref, PaymentReviewReason.STUCK_LIVE_PUSH)).isFalse();

        assertThat(flagged(ref)).as("a settled payment never shows as stuck").isFalse();
    }

    @Test
    void aStuckFlaggedPushThatSettlesWithAWrongAmountKeepsItsFlag() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        assertThat(flagged(ref)).isTrue();
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(flagged(ref)).as("AMOUNT_MISMATCH stays flagged").isTrue();
    }

    @Test
    void aStuckFlaggedPushSettledAsADuplicateKeepsItsFlag() {
        Subscription subscription = h.pending(4500);
        ChargeRef first = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Expired());
        ChargeRef second = pushFor(subscription);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(second, new ChargeStatus.Unreachable("transport"));
        assertThat(flagged(second)).isTrue();
        h.applier.apply(first, new ChargeStatus.Succeeded(h.clock.instant()));

        h.applier.apply(second, new ChargeStatus.Succeeded(h.clock.instant().plusSeconds(1)));

        assertThat(flagged(second)).as("DUPLICATE_PAYMENT stays flagged").isTrue();
        assertThat(flagged(first)).isTrue();
    }

    @Test
    void aSecondPaymentForAnAlreadyPaidCycleIsFlaggedAsADuplicate() {
        Subscription subscription = h.pending(4500);
        ChargeRef first = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Expired());
        ChargeRef second = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Succeeded(h.clock.instant()));

        h.applier.apply(second, new ChargeStatus.Succeeded(h.clock.instant().plusSeconds(1)));

        assertThat(flagged(first)).as("the pair is flagged together").isTrue();
        assertThat(flagged(second)).isTrue();
        assertThat(h.eventsOf(SubscriptionActivated.class)).hasSize(1);
    }

    @Test
    void expiredClosesALivePushAndFreesTheCycle() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);

        h.applier.apply(ref, new ChargeStatus.Expired());

        assertThat(h.payment(ref).status()).isEqualTo("EXPIRED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void notFoundFailsASubmittingRowOnlyOnceItIsOldEnoughAndUnreachableChangesNothing() {
        Subscription subscription = h.pending(4500);
        h.gateway.willRespond(new ChargeStatus.Unreachable("transport"));
        h.charging.charge(subscription.id());
        ChargeRef ref = h.liveRefOf(subscription.id());

        h.applier.apply(ref, new ChargeStatus.NotFound());
        assertThat(h.payment(ref).status()).isEqualTo("SUBMITTING");
        h.clock.advance(Duration.ofMinutes(11));
        h.applier.apply(ref, new ChargeStatus.Unreachable("x"));
        assertThat(h.payment(ref).status()).isEqualTo("SUBMITTING");
        h.applier.apply(ref, new ChargeStatus.NotFound());

        assertThat(h.payment(ref).status()).isEqualTo("FAILED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(h.eventsOf(SubscriptionPastDue.class)).isEmpty();
    }

    @Test
    void anUnknownReferenceIsIgnored() {
        h.applier.apply(new ChargeRef("ZZZZZZZZZZZZ"), new ChargeStatus.Succeeded(Instant.now()));

        assertThat(h.events).isEmpty();
    }

    @Test
    void settleExpiredClosesPendingAndNotFoundButLeavesUnreachableLive() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);

        h.applier.settleExpired(ref, new ChargeStatus.Unreachable("x"));
        assertThat(h.payment(ref).status()).isEqualTo("PENDING");
        h.applier.settleExpired(ref, new ChargeStatus.NotFound());

        assertThat(h.payment(ref).status()).isEqualTo("EXPIRED");
        assertThat(subscription.id()).isNotEqualTo(UUID.randomUUID());
    }

    @Test
    void payingTheStarterPriceNeverActivatesAfterThePlanWasRepointedToPremium() {
        // O ataque: push de 45,00 enviado; o plano é reapontado para um de 99,00 (a guarda HTTP falhou ou foi contornada);
        // o pagador aprova os 45,00. A defesa em profundidade recusa aplicar e marca o pagamento para operações.
        Subscription subscription = h.pending(4500);
        ChargeRef ref = pushFor(subscription);
        UUID premium = pt.servimatch.testsupport.TestDatabase.createPlan(h.jdbc, 9900);
        // O domínio já recusa este repoint (theDomainRefusesToRepointPlanOrPayerWhileAPushIsLive); o UPDATE simula
        // uma escrita que contorne essa guarda para provar a defesa em profundidade do montante.
        h.jdbc.sql("UPDATE subscription SET plan_id = :plan, agreed_amount_cents = 9900 WHERE id = :id")
                .param("plan", premium).param("id", subscription.id()).update();
        assertThat(h.reload(subscription.id()).agreedAmountCents()).isEqualTo(9900L);

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(flagged(ref)).isTrue();
        assertThat(h.eventsOf(SubscriptionActivated.class)).isEmpty();
    }

    @Test
    void aRenewalPaidForTheWrongAmountIsNotAppliedEither() {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.reload(active.id()).status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(flagged(ref)).isTrue();
    }

    @Test
    void aSamePlanRetryAfterAnAdminPriceRiseDoesNotRepriceUnderALivePush() {
        Subscription subscription = h.pending(4500);
        UUID planId = subscription.planId();
        ChargeRef ref = pushFor(subscription);
        h.jdbc.sql("UPDATE subscription_plan SET price_amount_cents = 9900 WHERE id = :id").param("id", planId).update();

        // O duplo clique / retry do mesmo plano e pagador: não pode reapreçar a subscrição com o push de 45,00 vivo.
        Subscription retried = h.lifecycle.createPending(subscription.providerId(), planId, PaymentsHarness.PAYER, h.payments::hasLivePush);
        assertThat(retried.agreedAmountCents()).isEqualTo(4500L);

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(flagged(ref)).isFalse();
    }

    @Test
    void theDomainRefusesToRepointPlanOrPayerWhileAPushIsLive() {
        Subscription subscription = h.pending(4500);
        pushFor(subscription);
        UUID premium = pt.servimatch.testsupport.TestDatabase.createPlan(h.jdbc, 9900);

        org.assertj.core.api.Assertions.assertThatThrownBy(
                        () -> h.lifecycle.createPending(subscription.providerId(), premium, PaymentsHarness.PAYER, h.payments::hasLivePush))
                .isInstanceOf(pt.servimatch.modules.billing.PaymentInProgressException.class);
        assertThat(h.reload(subscription.id()).planId()).isEqualTo(subscription.planId());
        assertThat(h.reload(subscription.id()).agreedAmountCents()).isEqualTo(4500L);
    }
}
