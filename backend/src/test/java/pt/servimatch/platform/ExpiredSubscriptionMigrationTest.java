package pt.servimatch.platform;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * V24 -> V25 sobre uma base que já contém uma subscrição {@code EXPIRED} (o que a
 * {@code main} antiga escrevia). O teste de schema normal corre o V25 sobre uma base
 * vazia, pelo que o {@code UPDATE ... SET status = 'CANCELLED'} nunca é exercido: se o
 * {@code CHECK} fosse recriado antes do {@code UPDATE}, a migração falharia só numa
 * base real. Contentor próprio (não o {@code SharedPostgis}, já no schema final) e
 * apenas {@code db/migration}: não lê {@code db/seed}.
 */
@Testcontainers
class ExpiredSubscriptionMigrationTest {

    @Container
    private static final PostgreSQLContainer<?> POSTGRES = new PostgreSQLContainer<>(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"))
            .withDatabaseName("servimatch_v25")
            .withUsername("servimatch")
            .withPassword("servimatch");

    @Test
    void expiredSubscriptionBecomesCancelledAndTheNewCheckIsInPlace() throws Exception {
        Flyway toV24 = flyway("24");
        toV24.migrate();
        assertThat(toV24.info().current().getVersion().getVersion()).isEqualTo("24");

        UUID userId = UUID.randomUUID();
        UUID providerId = UUID.randomUUID();
        UUID planId = UUID.randomUUID();
        UUID subscriptionId = UUID.randomUUID();
        try (Connection c = connection(); Statement s = c.createStatement()) {
            s.execute("INSERT INTO users (id, keycloak_sub, email, display_name) VALUES ('" + userId
                    + "', 'kc-v25', 'v25@example.test', 'V25')");
            s.execute("INSERT INTO provider_profile (id, user_id) VALUES ('" + providerId + "', '" + userId + "')");
            s.execute("INSERT INTO subscription_plan (id, code, name, price_amount_cents) VALUES ('" + planId
                    + "', 'v25-plan', 'V25', 5000)");
            // Gateway Stripe-era e preço acordado nulo: o estado que o main antigo deixava.
            s.execute("INSERT INTO subscription (id, provider_id, plan_id, status, gateway, current_period_start, current_period_end) "
                    + "VALUES ('" + subscriptionId + "', '" + providerId + "', '" + planId
                    + "', 'EXPIRED', 'stripe', now() - interval '60 days', now() - interval '30 days')");
        }

        Flyway latest = flyway(null);
        latest.migrate();
        assertThat(latest.info().pending()).isEmpty();

        try (Connection c = connection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT status, agreed_amount_cents FROM subscription WHERE id = ?")) {
            ps.setObject(1, subscriptionId);
            try (ResultSet rs = ps.executeQuery()) {
                assertThat(rs.next()).isTrue();
                assertThat(rs.getString("status")).isEqualTo("CANCELLED");
                assertThat(rs.getLong("agreed_amount_cents")).isEqualTo(5000L);
            }
        }
        try (Connection c = connection(); Statement s = c.createStatement();
             ResultSet rs = s.executeQuery("SELECT pg_get_constraintdef(oid) FROM pg_constraint "
                     + "WHERE conname = 'subscription_status_check' AND conrelid = 'subscription'::regclass")) {
            assertThat(rs.next()).as("subscription_status_check exists").isTrue();
            assertThat(rs.getString(1)).contains("CANCELLED").doesNotContain("EXPIRED");
        }
    }

    private static Flyway flyway(String target) {
        var cfg = Flyway.configure()
                .dataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword())
                .locations("classpath:db/migration");
        if (target != null) {
            cfg.target(target);
        }
        return cfg.load();
    }

    private static Connection connection() throws SQLException {
        return DriverManager.getConnection(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword());
    }
}
