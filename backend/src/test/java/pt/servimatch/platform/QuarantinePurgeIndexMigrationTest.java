package pt.servimatch.platform;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * V26 (issue #38): o SELECT interno da purga de quarentena usa o índice parcial.
 * Contentor próprio, só {@code db/migration}. A tabela é populada com muitos eventos
 * verificados e poucos em quarentena, para o plano refletir a realidade.
 */
@Testcontainers
class QuarantinePurgeIndexMigrationTest {

    private static final String INDEX = "idx_payment_gateway_event_unverified_received_at";

    @Container
    private static final PostgreSQLContainer<?> POSTGRES = new PostgreSQLContainer<>(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"))
            .withDatabaseName("servimatch_v26")
            .withUsername("servimatch")
            .withPassword("servimatch");

    @Test
    void purgeInnerSelectUsesThePartialIndex() throws Exception {
        Flyway.configure()
                .dataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword())
                .load().migrate();

        try (Connection c = POSTGRES.createConnection(""); Statement s = c.createStatement()) {
            // Índice criado, válido e parcial sobre signature_verified = false.
            try (ResultSet r = s.executeQuery("select pg_get_indexdef(i.indexrelid), i.indisvalid from pg_index i "
                    + "join pg_class k on k.oid = i.indexrelid where k.relname = '" + INDEX + "'")) {
                assertThat(r.next()).isTrue();
                assertThat(r.getString(1)).contains("(received_at)").contains("signature_verified = false");
                assertThat(r.getBoolean(2)).isTrue();
            }

            s.execute("insert into payment_gateway_event (gateway, raw_event_id, payload, signature_verified, received_at) "
                    + "select 'imaliway', 'evt-' || g, '{}'::jsonb, true, now() - (g || ' minutes')::interval "
                    + "from generate_series(1, 20000) g");
            s.execute("insert into payment_gateway_event (gateway, raw_event_id, payload, signature_verified, received_at) "
                    + "select 'imaliway', 'quarantine:' || g, '{}'::jsonb, false, now() - (g || ' days')::interval "
                    + "from generate_series(1, 50) g");
            s.execute("analyze payment_gateway_event");

            StringBuilder plan = new StringBuilder();
            try (ResultSet r = s.executeQuery("explain select id from payment_gateway_event "
                    + "where signature_verified = false and raw_event_id like 'quarantine:%' "
                    + "and received_at < now() - interval '30 days' limit 1000")) {
                while (r.next()) {
                    plan.append(r.getString(1)).append('\n');
                }
            }
            System.out.println("EXPLAIN purge inner select:\n" + plan);
            assertThat(plan.toString()).contains(INDEX).doesNotContain("Seq Scan");
        }
    }
}
