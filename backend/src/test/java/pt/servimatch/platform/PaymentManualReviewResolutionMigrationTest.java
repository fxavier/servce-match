package pt.servimatch.platform;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** V27 (issue #22): colunas e CHECKs de resolução da revisão manual, e o plano do índice da lista. */
@Testcontainers
class PaymentManualReviewResolutionMigrationTest {

    @Container
    private static final PostgreSQLContainer<?> POSTGRES = new PostgreSQLContainer<>(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"))
            .withDatabaseName("servimatch_v27")
            .withUsername("servimatch")
            .withPassword("servimatch");

    private static final String BASE_COLS = "(provider_id, amount_cents, currency, transaction_id, status";

    @Test
    void checksEnforceEnumsConsistencyAndTheListUsesThePartialIndex() throws Exception {
        Flyway.configure()
                .dataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword())
                .load().migrate();

        try (Connection c = POSTGRES.createConnection(""); Statement s = c.createStatement()) {
            s.execute("set session_replication_role = replica"); // dispensa a FK de provider_id nos inserts de teste

            String pid = "'00000000-0000-0000-0000-000000000001'";
            // Linha sinalizada sem resolução: válida (motivo opcional).
            s.execute("insert into payment " + BASE_COLS + ", requires_manual_review, review_reason) values ("
                    + pid + ", 100, 'MZN', 'AAAAAAAAAA01', 'SUCCEEDED', true, 'AMOUNT_MISMATCH')");
            // Resolvida por completo: válida.
            s.execute("insert into payment " + BASE_COLS + ", requires_manual_review, review_reason, review_outcome, "
                    + "reviewed_by, reviewed_at, review_note) values (" + pid
                    + ", 100, 'MZN', 'AAAAAAAAAA02', 'SUCCEEDED', true, 'DUPLICATE_PAYMENT', 'NO_ACTION_NEEDED', "
                    + "'sub-admin', now(), 'ok')");

            rejects(s, "review_reason", "requires_manual_review, review_reason) values (true, 'NOPE')", "g-3");
            rejects(s, "review_outcome", "requires_manual_review, review_outcome, reviewed_by, reviewed_at, review_note) "
                    + "values (true, 'WRONG', 's', now(), 'n')", "g-4");
            // Resolução parcial (sem nota) e sem sinalizador.
            rejects(s, "consistency", "requires_manual_review, review_outcome, reviewed_by, reviewed_at) "
                    + "values (true, 'NO_ACTION_NEEDED', 's', now())", "g-5");
            rejects(s, "consistency", "requires_manual_review, review_outcome, reviewed_by, reviewed_at, review_note) "
                    + "values (false, 'NO_ACTION_NEEDED', 's', now(), 'n')", "g-6");
            rejects(s, "note_length", "requires_manual_review, review_outcome, reviewed_by, reviewed_at, review_note) "
                    + "values (true, 'NO_ACTION_NEEDED', 's', now(), repeat('x', 2001))", "g-7");

            s.execute("insert into payment " + BASE_COLS + ", requires_manual_review) "
                    + "select " + pid + ", 1, 'MZN', lpad(g::text, 12, 'B'), 'SUCCEEDED', false from generate_series(1, 20000) g");
            s.execute("analyze payment");

            StringBuilder plan = new StringBuilder();
            try (ResultSet r = s.executeQuery("explain select id from payment where requires_manual_review "
                    + "and (created_at, id) < (now() + interval '1 day', 'ffffffff-ffff-ffff-ffff-ffffffffffff'::uuid) "
                    + "order by created_at desc, id desc limit 20")) {
                while (r.next()) {
                    plan.append(r.getString(1)).append('\n');
                }
            }
            System.out.println("EXPLAIN admin payments list:\n" + plan);
            assertThat(plan.toString()).contains("idx_payment_manual_review_created_at").doesNotContain("Seq Scan").doesNotContain("Sort");
        }
    }

    private static void rejects(Statement s, String constraintHint, String tail, String gatewayId) {
        assertThatThrownBy(() -> s.execute("insert into payment " + BASE_COLS + ", " + tail
                .replace("values (", "values ('00000000-0000-0000-0000-000000000001', 100, 'MZN', '" + gatewayId + "', 'SUCCEEDED', ")))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("check");
    }
}
