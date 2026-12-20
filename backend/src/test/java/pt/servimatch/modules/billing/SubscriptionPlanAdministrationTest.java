package pt.servimatch.modules.billing;

import pt.servimatch.testsupport.SubscriptionFixtures;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionPlanAdministration;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.platform.audit.JdbcAuditLogWriter;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Edição administrativa de planos (ADR-0019) contra Postgres real. Cada teste cria o seu
 * plano descartável, para nunca alterar os planos semeados partilhados com outros testes.
 */
class SubscriptionPlanAdministrationTest {

    private static final PayerAccount PAYER = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);

    private final JdbcClient jdbcClient = TestDatabase.jdbcClient();
    private final JdbcSubscriptionPlanRepository plans = new JdbcSubscriptionPlanRepository(jdbcClient);
    private final DefaultSubscriptionPlanAdministration administration = new DefaultSubscriptionPlanAdministration(
            plans, new JdbcAuditLogWriter(jdbcClient, new ObjectMapper()));
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            plans, new JdbcSubscriptionRepository(jdbcClient), (ApplicationEventPublisher) event -> { });

    /**
     * Os planos descartáveis ficam ativos na base partilhada e alguns recebem limites
     * (por exemplo {@code maxAreas = 1}); sem este fecho, o limite mais restritivo entre os
     * planos ativos (D32) passaria a valer para os testes seguintes, conforme a ordem de execução.
     */
    @AfterEach
    void retireThrowawayPlans() {
        jdbcClient.sql("UPDATE subscription_plan SET active = false WHERE code LIKE 'test-%'").update();
    }

    private UUID adminUser() {
        UUID id = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO users (id, keycloak_sub, email, display_name) VALUES (:id, :sub, :email, 'Admin Test')")
                .param("id", id).param("sub", "kc-" + id).param("email", id + "@example.test").update();
        return id;
    }

    private SubscriptionPlan plan(long priceCents) {
        UUID id = TestDatabase.createPlan(jdbcClient, priceCents);
        return plans.findById(id).orElseThrow();
    }

    private static PlanChanges changes(SubscriptionPlan current, long price) {
        return new PlanChanges("Novo nome", price, "MZN", 5, null, 20, true, true);
    }

    private long auditRows(UUID planId) {
        return jdbcClient.sql("SELECT count(*) FROM audit_log WHERE action = 'subscription_plan.updated' AND target_id = :id")
                .param("id", planId).query(Long.class).single();
    }

    @Test
    void updateChangesFieldsAndWritesExactlyOneAuditRowByTheAdmin() {
        SubscriptionPlan before = plan(4500);
        UUID admin = adminUser();

        SubscriptionPlan after = administration.update(before.code(), changes(before, 7000), admin).orElseThrow();

        assertThat(after.name()).isEqualTo("Novo nome");
        assertThat(after.priceAmountCents()).isEqualTo(7000);
        assertThat(after.maxCategories()).isEqualTo(5);
        assertThat(after.maxAreas()).isNull();
        assertThat(after.rankingBoost()).isEqualTo(20);
        assertThat(after.hasBadge()).isTrue();
        assertThat(after.priceCurrency()).isEqualTo("MZN");
        assertThat(auditRows(before.id())).isEqualTo(1);
        assertThat(jdbcClient.sql("SELECT actor_id FROM audit_log WHERE target_id = :id")
                .param("id", before.id()).query(UUID.class).single()).isEqualTo(admin);
        String metadata = jdbcClient.sql("SELECT metadata::text FROM audit_log WHERE target_id = :id")
                .param("id", before.id()).query(String.class).single();
        assertThat(jdbcClient.sql("SELECT metadata->>'from_price' FROM audit_log WHERE target_id = :id")
                .param("id", before.id()).query(String.class).single()).isEqualTo("4500");
        assertThat(jdbcClient.sql("SELECT metadata->>'to_price' FROM audit_log WHERE target_id = :id")
                .param("id", before.id()).query(String.class).single()).isEqualTo("7000");
        assertThat(metadata).contains("4500").contains("7000").contains("price")
                .contains("\"from_name\": \"Test Plan\"").contains("\"to_name\": \"Novo nome\"")
                .contains("\"from_maxCategories\": \"unlimited\"").contains("\"to_maxCategories\": \"5\"")
                .contains("\"from_rankingBoost\": \"0\"").contains("\"to_rankingBoost\": \"20\"")
                .contains("\"from_hasBadge\": \"false\"").contains("\"to_hasBadge\": \"true\"");
    }

    @Test
    void identicalUpdateWritesNothingAndAuditsNothing() {
        SubscriptionPlan before = plan(4500);
        PlanChanges same = new PlanChanges(before.name(), before.priceAmountCents(), before.priceCurrency(),
                before.maxCategories(), before.maxAreas(), before.rankingBoost(), before.hasBadge(), before.active());

        Optional<SubscriptionPlan> result = administration.update(before.code(), same, adminUser());

        assertThat(result).contains(before);
        assertThat(auditRows(before.id())).isZero();
    }

    @Test
    void repeatingTheSameUpdateAuditsOnlyOnce() {
        SubscriptionPlan before = plan(4500);
        UUID admin = adminUser();

        administration.update(before.code(), changes(before, 7000), admin);
        administration.update(before.code(), changes(before, 7000), admin);

        assertThat(auditRows(before.id())).isEqualTo(1);
    }

    @Test
    void unknownCodeIsEmptyAndAuditsNothing() {
        assertThat(administration.update("does-not-exist", new PlanChanges("X", 5000, "MZN", null, null, 0, false, true),
                adminUser())).isEmpty();
    }

    @Test
    void invalidValuesAreRejectedWithTheFieldName() {
        assertThatThrownBy(() -> new PlanChanges("X", 5000, "USD", null, null, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("price.currency");
        assertThatThrownBy(() -> new PlanChanges("X", 999, "MZN", null, null, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("price.amountCents");
        assertThatThrownBy(() -> new PlanChanges("X", 5000, "MZN", null, null, 101, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("rankingBoost");
        assertThatThrownBy(() -> new PlanChanges("X", 5000, "MZN", null, null, -1, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("rankingBoost");
        assertThatThrownBy(() -> new PlanChanges("X", 5000, "MZN", null, 0, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("maxAreas");
        assertThatThrownBy(() -> new PlanChanges("X", 5000, "MZN", 0, null, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("maxCategories");
        assertThatThrownBy(() -> new PlanChanges(" ", 5000, "MZN", null, null, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("name");
        assertThatThrownBy(() -> new PlanChanges("x".repeat(121), 5000, "MZN", null, null, 0, false, true))
                .isInstanceOf(IllegalArgumentException.class).hasMessage("name");
    }

    @Test
    void boundaryValuesAreAccepted() {
        SubscriptionPlan before = plan(4500);

        SubscriptionPlan after = administration.update(before.code(),
                new PlanChanges("X", 1000, "MZN", 1, 1, 100, false, true), adminUser()).orElseThrow();

        assertThat(after.priceAmountCents()).isEqualTo(1000);
        assertThat(after.rankingBoost()).isEqualTo(100);
    }

    @Test
    void priceChangeKeepsAgreedPriceOfExistingSubscriptionAndAppliesToNewOnes() {
        SubscriptionPlan before = plan(4500);
        Subscription existing = lifecycle.createPending(TestDatabase.createProvider(jdbcClient), before.id(), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);

        administration.update(before.code(), changes(before, 9000), adminUser());

        assertThat(lifecycle.findById(existing.id()).orElseThrow().agreedAmountCents()).isEqualTo(4500);
        Subscription fresh = lifecycle.createPending(TestDatabase.createProvider(jdbcClient), before.id(), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
        assertThat(fresh.agreedAmountCents()).isEqualTo(9000);
        ChargeTicket ticket = lifecycle.beginCharge(existing.id(), Instant.now()).orElseThrow();
        assertThat(ticket.amountCents()).isEqualTo(4500);
    }

    @Test
    void deactivatedPlanLeavesTheActiveListButExistingSubscriberStillRenewsAtAgreedPrice() {
        SubscriptionPlan before = plan(4500);
        Subscription subscription = lifecycle.createPending(TestDatabase.createProvider(jdbcClient), before.id(), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(1, ChronoUnit.HOURS).truncatedTo(ChronoUnit.MICROS);
        SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt);

        administration.update(before.code(),
                new PlanChanges(before.name(), 9000, "MZN", null, null, 0, false, false), adminUser());

        List<UUID> activeIds = lifecycle.listActivePlans().stream().map(SubscriptionPlan::id).toList();
        assertThat(activeIds).doesNotContain(before.id());
        assertThat(administration.listAll()).extracting(SubscriptionPlan::id).contains(before.id());
        ChargeTicket ticket = lifecycle.beginCharge(subscription.id(), Instant.now()).orElseThrow();
        assertThat(ticket.amountCents()).isEqualTo(4500);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.PAST_DUE);
    }

    @Test
    void concurrentIdenticalUpdatesAuditExactlyOnce() throws Exception {
        SubscriptionPlan before = plan(4500);
        UUID admin = adminUser();
        java.util.concurrent.CountDownLatch go = new java.util.concurrent.CountDownLatch(1);
        java.util.concurrent.ExecutorService pool = java.util.concurrent.Executors.newFixedThreadPool(2);
        // Sem contentor Spring não há @Transactional: o FOR UPDATE só segura o bloqueio dentro de uma transação.
        javax.sql.DataSource dataSource = TestDatabase.dataSource();
        JdbcClient txClient = JdbcClient.create(dataSource);
        DefaultSubscriptionPlanAdministration txAdministration = new DefaultSubscriptionPlanAdministration(
                new JdbcSubscriptionPlanRepository(txClient), new JdbcAuditLogWriter(txClient, new ObjectMapper()));
        org.springframework.transaction.support.TransactionTemplate tx =
                new org.springframework.transaction.support.TransactionTemplate(
                        new org.springframework.jdbc.datasource.DataSourceTransactionManager(dataSource));
        List<java.util.concurrent.Future<?>> runs = new java.util.ArrayList<>();
        for (int i = 0; i < 2; i++) {
            runs.add(pool.submit(() -> {
                go.await();
                return tx.execute(status -> txAdministration.update(before.code(), changes(before, 7000), admin));
            }));
        }
        go.countDown();
        try {
            for (java.util.concurrent.Future<?> run : runs) {
                run.get(10, java.util.concurrent.TimeUnit.SECONDS);
            }
        } finally {
            pool.shutdownNow();
        }

        assertThat(auditRows(before.id())).isEqualTo(1);
    }
}
