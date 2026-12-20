package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.NonRenewalPeriodEndJob;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.testsupport.SubscriptionFixtures;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * {@link SubscriptionLifecycle#planInForce}: dono único da regra "que subscrição define o plano"
 * (ADR-0019 D32 emendada). Estados alcançados pelo caminho de produção do módulo; cada teste cria
 * o seu próprio prestador e plano (sem estado partilhado).
 */
class PlanInForceTest {

    private final JdbcClient jdbc = TestDatabase.jdbcClient();
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbc), new JdbcSubscriptionRepository(jdbc),
            (ApplicationEventPublisher) e -> { });
    private final PayerAccount payer = new PayerAccount(Msisdn.parse("+258840000013"), MobileWallet.MPESA);

    private Subscription pending(UUID planId) {
        return lifecycle.createPending(TestDatabase.createProvider(jdbc), planId, payer, SubscriptionFixtures.NO_LIVE_PUSH);
    }

    private Subscription activeEnded(UUID planId, Duration endedAgo) {
        Subscription s = pending(planId);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        SubscriptionFixtures.confirm(lifecycle, s.id(), null, paidAt);
        return lifecycle.findById(s.id()).orElseThrow();
    }

    @Test
    void noSubscriptionHasNoPlanInForce() {
        assertThat(lifecycle.planInForce(TestDatabase.createProvider(jdbc))).isEmpty();
    }

    @Test
    void pendingSubscriptionHasNoPlanInForce() {
        Subscription s = pending(TestDatabase.createPlan(jdbc, 4500));
        assertThat(lifecycle.planInForce(s.providerId())).isEmpty();
    }

    @Test
    void activeSubscriptionSetsItsPlan() {
        UUID planId = TestDatabase.createPlan(jdbc, 4500);
        Subscription s = SubscriptionFixtures.activate(lifecycle, TestDatabase.createProvider(jdbc), planId);
        assertThat(lifecycle.planInForce(s.providerId())).hasValueSatisfying(plan -> {
            assertThat(plan.id()).isEqualTo(planId);
            assertThat(plan.hasBadge()).isFalse();
        });
    }

    @Test
    void activeSubscriptionKeepsItsPlanEvenAfterTheAdminDeactivatedIt() {
        UUID planId = TestDatabase.createPlan(jdbc, 4500);
        Subscription s = SubscriptionFixtures.activate(lifecycle, TestDatabase.createProvider(jdbc), planId);
        jdbc.sql("UPDATE subscription_plan SET active = FALSE WHERE id = :id").param("id", planId).update();
        assertThat(lifecycle.planInForce(s.providerId())).hasValueSatisfying(plan -> {
            assertThat(plan.id()).isEqualTo(planId);
            assertThat(plan.active()).isFalse();
        });
    }

    @Test
    void pastDueInsideGraceKeepsItsPlan() {
        UUID planId = TestDatabase.createPlan(jdbc, 4500);
        Subscription ended = activeEnded(planId, Duration.ofHours(1));
        lifecycle.beginCharge(ended.id(), Instant.now());
        assertThat(lifecycle.findById(ended.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(lifecycle.planInForce(ended.providerId())).hasValueSatisfying(p -> assertThat(p.id()).isEqualTo(planId));
    }

    @Test
    void pastDuePastGraceFailsClosedEvenBeforeTheCancellationJobRuns() {
        Subscription longEnded = activeEnded(TestDatabase.createPlan(jdbc, 4500), Duration.ofDays(5));
        lifecycle.beginCharge(longEnded.id(), longEnded.currentPeriodEnd().plusSeconds(1));
        Subscription pastDue = lifecycle.findById(longEnded.id()).orElseThrow();
        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.graceEndsAt()).isBefore(Instant.now());
        assertThat(lifecycle.planInForce(longEnded.providerId())).isEmpty();
    }

    @Test
    void pastDueWithoutGraceFailsClosed() {
        Subscription s = activeEnded(TestDatabase.createPlan(jdbc, 4500), Duration.ofHours(1));
        lifecycle.beginCharge(s.id(), Instant.now());
        jdbc.sql("UPDATE subscription SET grace_ends_at = NULL WHERE id = :id").param("id", s.id()).update();
        assertThat(lifecycle.planInForce(s.providerId())).isEmpty();
    }

    @Test
    void cancelledSubscriptionHasNoPlanInForce() {
        UUID providerId = TestDatabase.createProvider(jdbc);
        SubscriptionFixtures.activate(lifecycle, providerId, TestDatabase.createPlan(jdbc, 4500));
        assertThat(lifecycle.planInForce(providerId)).isPresent();
        SubscriptionFixtures.cancelThroughNonRenewal(lifecycle,
                new NonRenewalPeriodEndJob(new JdbcSubscriptionRepository(jdbc), (ApplicationEventPublisher) e -> { }, Clock.systemUTC()),
                jdbc, providerId);
        assertThat(lifecycle.planInForce(providerId)).isEmpty();
    }

    @Test
    void activeWithNonRenewalWhosePeriodEndedFailsClosedWhileTheJobHasNotRun() {
        // openRenewalCycle skips cancel_at_period_end, so the row stays ACTIVE until the job runs;
        // visibility is already false and so must be the plan. Only the period (time) is written directly.
        UUID providerId = TestDatabase.createProvider(jdbc);
        Subscription s = SubscriptionFixtures.activate(lifecycle, providerId, TestDatabase.createPlan(jdbc, 4500));
        lifecycle.declareNonRenewal(s.id());
        jdbc.sql("""
                UPDATE subscription SET current_period_start = now() - interval '31 days',
                       current_period_end = now() - interval '1 hour' WHERE id = :id""")
                .param("id", s.id()).update();
        Subscription stuck = lifecycle.findById(s.id()).orElseThrow();
        assertThat(stuck.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(lifecycle.isVisibilityEligible(providerId)).isFalse();
        assertThat(lifecycle.planInForce(providerId)).isEmpty();
    }
}
