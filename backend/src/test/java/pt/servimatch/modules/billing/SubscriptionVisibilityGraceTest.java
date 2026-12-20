package pt.servimatch.modules.billing;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * O literal único de visibilidade (ADR-0018 D13) executado contra Postgres,
 * com subscrições levadas ao estado pelo caminho de produção do módulo.
 */
class SubscriptionVisibilityGraceTest {

    private final JdbcClient jdbc = TestDatabase.jdbcClient();
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbc), new JdbcSubscriptionRepository(jdbc),
            (ApplicationEventPublisher) e -> { });
    private final PayerAccount payer = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);

    private boolean visibleViaFragment(UUID providerId) {
        String sql = "SELECT EXISTS (SELECT 1 FROM subscription s WHERE 1=1 AND s.provider_id = :providerId AND "
                + SubscriptionVisibilitySql.grantsVisibilityPredicate("s") + ")";
        return Boolean.TRUE.equals(jdbc.sql(sql).param("providerId", providerId)
                .param("visibilityToleranceSeconds", 0).query(Boolean.class).single());
    }

    /** Subscrição ACTIVE cujo período terminou há {@code endedAgo}. */
    private Subscription activeEnded(Duration endedAgo) {
        Subscription s = lifecycle.createPending(TestDatabase.createProvider(jdbc), TestDatabase.createPlan(jdbc, 4500), payer, SubscriptionFixtures.NO_LIVE_PUSH);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        SubscriptionFixtures.confirm(lifecycle, s.id(), null, paidAt);
        return lifecycle.findById(s.id()).orElseThrow();
    }

    @Test
    void pendingNeverGrantsVisibility() {
        Subscription s = lifecycle.createPending(TestDatabase.createProvider(jdbc), TestDatabase.createPlan(jdbc, 4500), payer, SubscriptionFixtures.NO_LIVE_PUSH);
        assertThat(visibleViaFragment(s.providerId())).isFalse();
    }

    @Test
    void pastDueInsideGraceIsVisibleAfterPeriodEndAndHiddenOnceGraceHasPassed() {
        Subscription ended = activeEnded(Duration.ofHours(1));
        assertThat(visibleViaFragment(ended.providerId())).isFalse();
        lifecycle.beginCharge(ended.id(), Instant.now());
        assertThat(visibleViaFragment(ended.providerId())).isTrue();

        Subscription longEnded = activeEnded(Duration.ofDays(5));
        lifecycle.beginCharge(longEnded.id(), longEnded.currentPeriodEnd().plusSeconds(1));
        assertThat(lifecycle.findById(longEnded.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(visibleViaFragment(longEnded.providerId())).isFalse();
    }

    @Test
    void pastDueWithoutGraceAndWithEndedPeriodIsHidden() {
        // Falha fechada: grace_ends_at NULL nega. A transição que o escreve é a do teste
        // pastDueInsideGraceIsVisibleAfterPeriodEndAndHiddenOnceGraceHasPassed; o UPDATE só
        // reproduz a linha sem graça (a CHECK da migração só proíbe graça fora de PAST_DUE).
        Subscription s = activeEnded(Duration.ofHours(1));
        lifecycle.beginCharge(s.id(), Instant.now());
        assertThat(visibleViaFragment(s.providerId())).isTrue();
        jdbc.sql("UPDATE subscription SET grace_ends_at = NULL WHERE id = :id").param("id", s.id()).update();

        Subscription pastDue = lifecycle.findById(s.id()).orElseThrow();
        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.graceEndsAt()).isNull();
        assertThat(visibleViaFragment(s.providerId())).isFalse();
    }

    @Test
    void fragmentBehavesAsASingleBooleanNextToOtherAndTerms() {
        Subscription visible = activeEnded(Duration.ofHours(1));
        lifecycle.beginCharge(visible.id(), Instant.now());
        UUID someoneElse = TestDatabase.createProvider(jdbc);

        // Sem parênteses exteriores, "p = X AND a OR b" aceitaria a linha visível de outro prestador.
        assertThat(visibleViaFragment(someoneElse)).isFalse();
        assertThat(visibleViaFragment(visible.providerId())).isTrue();
    }
}
