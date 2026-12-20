package pt.servimatch.platform;

import org.flywaydb.core.Flyway;
import org.flywaydb.core.api.output.MigrateResult;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;

import java.sql.SQLException;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Prova mínima de que {@code org.testcontainers:postgresql} e
 * {@code org.testcontainers:junit-jupiter} (backend/pom.xml) funcionam de
 * facto, não apenas declarados: arranca um {@code postgis/postgis:16-3.4}
 * real, aplica todas as migrações Flyway de {@code db/migration} e confirma
 * o estado resultante do schema. É a base sobre a qual os módulos de
 * domínio (`backend-domain`, `backend-matching`, `backend-payments`) devem
 * construir as suas próprias suítes de integração — ver CLAUDE.md §5 e o
 * pedido do agente `backend-matching` que motivou esta dependência.
 */
@Testcontainers
class TestcontainersPostgisMigrationTest {

    @Container
    private static final PostgreSQLContainer<?> POSTGRES = new PostgreSQLContainer<>(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"))
            .withDatabaseName("servimatch")
            .withUsername("servimatch")
            .withPassword("servimatch");

    @Test
    void appliesAllMigrationsAgainstARealPostgisContainer() throws Exception {
        Flyway flyway = Flyway.configure()
                .dataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword())
                .load();

        MigrateResult result = flyway.migrate();

        assertThat(result.success).isTrue();
        // A ordem entre testes é livre: pode já ter migrado em @BeforeAll, por isso confirma-se o estado aplicado.
        assertThat(flyway.info().applied()).isNotEmpty();

        try (Connection connection = flyway.getConfiguration().getDataSource().getConnection();
             Statement statement = connection.createStatement();
             ResultSet extensions = statement.executeQuery(
                     "select extname from pg_extension where extname in ('postgis', 'pg_trgm', 'unaccent')")) {
            int found = 0;
            while (extensions.next()) {
                found++;
            }
            assertThat(found).isEqualTo(3);
        }
    }

    @BeforeAll
    static void migrate() {
        Flyway.configure()
                .dataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword())
                .load()
                .migrate();
    }

    @Test
    void administrativeDivisionsAreReferenceData() throws Exception {
        assertThat(count("select count(*) from province")).isEqualTo(11);
        assertThat(count("select count(*) from district")).isEqualTo(161);
        assertThat(count("select count(*) from district where code in ('MOZ.011.001', 'MOZ.011.003', 'MOZ.010.001')"))
                .isEqualTo(3);
    }

    @Test
    void seededPlansPriceInCentavosOfMetical() throws Exception {
        try (Connection connection = connection();
             Statement statement = connection.createStatement();
             ResultSet plans = statement.executeQuery(
                     "select code, price_amount_cents, price_currency from subscription_plan "
                             + "where code in ('starter', 'professional', 'premium') order by price_amount_cents")) {
            assertThat(plans.next()).isTrue();
            assertThat(plans.getString(1)).isEqualTo("starter");
            assertThat(plans.getLong(2)).isEqualTo(50_000);
            assertThat(plans.next()).isTrue();
            assertThat(plans.getString(1)).isEqualTo("professional");
            assertThat(plans.getLong(2)).isEqualTo(120_000);
            assertThat(plans.next()).isTrue();
            assertThat(plans.getString(1)).isEqualTo("premium");
            assertThat(plans.getLong(2)).isEqualTo(250_000);
            assertThat(plans.getString(3)).isEqualTo("MZN");
        }
    }

    /** ADR-0019 D21; a CHECK é criada pelo plano 011 (fase CONTRACT). */
    @Test
    void planPriceBelowTheMinimumIsRejected() throws Exception {
        assertThatThrownBy(() -> execute("insert into subscription_plan (code, name, price_amount_cents) "
                + "values ('too-cheap-" + UUID.randomUUID() + "', 'Too cheap', 999)"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("chk_subscription_plan_price_min");
    }

    /** ADR-0017: depois da fase CONTRACT, {@code address_region_code} tem FK para {@code district}. */
    @Test
    void serviceRequestRegionCodeMustReferenceADistrict() throws Exception {
        UUID userId = insertUser();
        UUID categoryId = UUID.randomUUID();
        execute("insert into category (id, slug, name) values ('" + categoryId + "', 'cat-" + categoryId + "', 'Cat')");
        assertThatThrownBy(() -> execute("insert into service_request (customer_id, category_id, title, address_region_code) "
                + "values ('" + userId + "', '" + categoryId + "', 'Fuga', 'PT-LIS')"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("fk_service_request_address_region_code");
    }

    @Test
    void providerServiceAreaRegionCodeMustReferenceADistrict() throws Exception {
        UUID userId = insertUser();
        UUID providerId = UUID.randomUUID();
        execute("insert into provider_profile (id, user_id) values ('" + providerId + "', '" + userId + "')");
        assertThatThrownBy(() -> execute("insert into provider_service_area (provider_id, mode, region_code) "
                + "values ('" + providerId + "', 'ADMIN_REGION', 'PT-LIS')"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("fk_provider_service_area_region_code");
    }

    /** ADR-0018: o único gateway é o iMaliWay. */
    @Test
    void gatewayEventsAcceptOnlyImaliway() throws Exception {
        assertThatThrownBy(() -> execute("insert into payment_gateway_event (gateway, raw_event_id, payload) "
                + "values ('stripe', 'evt-" + UUID.randomUUID() + "', '{}'::jsonb)"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("chk_payment_gateway_event_gateway");
        execute("insert into payment_gateway_event (gateway, raw_event_id, payload) "
                + "values ('imaliway', 'evt-" + UUID.randomUUID() + "', '{}'::jsonb)");
    }

    @Test
    void paymentTransactionIdIsMandatory() throws Exception {
        UUID subscriptionId = insertPendingSubscription();
        UUID providerId = providerOf(subscriptionId);
        assertThatThrownBy(() -> execute("insert into payment (subscription_id, provider_id, amount_cents, transaction_id, "
                + "cycle_paid_from, status) values ('" + subscriptionId + "', '" + providerId
                + "', 50000, null, '2026-12-01T00:00:00Z', 'PENDING')"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("transaction_id");
    }

    @Test
    void subscriptionAgreedPriceIsMandatory() throws Exception {
        UUID userId = insertUser();
        UUID providerId = UUID.randomUUID();
        execute("insert into provider_profile (id, user_id) values ('" + providerId + "', '" + userId + "')");
        assertThatThrownBy(() -> execute("insert into subscription (provider_id, plan_id, status, agreed_amount_cents, "
                + "agreed_currency) select '" + providerId + "', id, 'PENDING', null, null "
                + "from subscription_plan where code = 'starter'"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("agreed_amount_cents");
    }

    @Test
    void subscriptionStatusExpiredIsRejected() throws Exception {
        UUID userId = insertUser();
        UUID providerId = UUID.randomUUID();
        execute("insert into provider_profile (id, user_id) values ('" + providerId + "', '" + userId + "')");
        assertThatThrownBy(() -> execute("insert into subscription (provider_id, plan_id, status, agreed_amount_cents, "
                + "agreed_currency) select '" + providerId + "', id, 'EXPIRED', price_amount_cents, price_currency "
                + "from subscription_plan where code = 'starter'"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("subscription_status_check");
    }

    @Test
    void aSecondLivePushForTheSameCycleIsRejectedButADifferentCycleIsAccepted() throws Exception {
        UUID subscriptionId = insertPendingSubscription();
        UUID providerId = providerOf(subscriptionId);
        String cycle = "'2026-12-01T00:00:00Z'";

        insertPayment(subscriptionId, providerId, "AAAAAAAAAAA1", cycle, "PENDING");

        assertThatThrownBy(() -> insertPayment(subscriptionId, providerId, "AAAAAAAAAAA2", cycle, "SUBMITTING"))
                .isInstanceOf(SQLException.class)
                .hasMessageContaining("uq_payment_one_live_push_per_cycle");

        // Outro ciclo, ou o mesmo ciclo depois de o push anterior terminar, não colide.
        insertPayment(subscriptionId, providerId, "AAAAAAAAAAA3", "'2027-01-01T00:00:00Z'", "PENDING");
        insertPayment(subscriptionId, providerId, "AAAAAAAAAAA4", cycle, "FAILED");
    }

    // ---------------------------------------------------------------- Helpers

    private static Connection connection() throws SQLException {
        return java.sql.DriverManager.getConnection(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword());
    }

    private static void execute(String sql) throws SQLException {
        try (Connection connection = connection(); Statement statement = connection.createStatement()) {
            statement.execute(sql);
        }
    }

    private static long count(String sql) throws SQLException {
        try (Connection connection = connection();
             Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery(sql)) {
            result.next();
            return result.getLong(1);
        }
    }

    private static UUID insertUser() throws SQLException {
        UUID userId = UUID.randomUUID();
        execute("insert into users (id, keycloak_sub, email, display_name) values ('" + userId + "', 'kc-" + userId
                + "', '" + userId + "@example.test', 'Migration Test')");
        return userId;
    }

    private static UUID insertPendingSubscription() throws SQLException {
        UUID userId = insertUser();
        UUID providerId = UUID.randomUUID();
        execute("insert into provider_profile (id, user_id) values ('" + providerId + "', '" + userId + "')");
        execute("insert into subscription (provider_id, plan_id, status, agreed_amount_cents, agreed_currency) "
                + "select '" + providerId + "', id, 'PENDING', price_amount_cents, price_currency "
                + "from subscription_plan where code = 'starter'");
        return UUID.fromString(stringOf("select id from subscription where provider_id = '" + providerId + "'"));
    }

    private static UUID providerOf(UUID subscriptionId) throws SQLException {
        return UUID.fromString(stringOf("select provider_id from subscription where id = '" + subscriptionId + "'"));
    }

    private static String stringOf(String sql) throws SQLException {
        try (Connection connection = connection();
             Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery(sql)) {
            result.next();
            return result.getString(1);
        }
    }

    private static void insertPayment(UUID subscriptionId, UUID providerId, String transactionId, String cyclePaidFrom,
                                      String status) throws SQLException {
        execute("insert into payment (subscription_id, provider_id, amount_cents, transaction_id, cycle_paid_from, status) "
                + "values ('" + subscriptionId + "', '" + providerId + "', 50000, '" + transactionId + "', "
                + cyclePaidFrom + ", '" + status + "')");
    }
}
