package pt.servimatch.config;

import java.nio.file.Files;
import java.nio.file.Path;

import org.flywaydb.core.Flyway;
import org.flywaydb.core.api.exception.FlywayValidateException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import pt.servimatch.testsupport.SharedPostgis;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * #52: reproduz o defeito com a API do Flyway. Usa localizações temporárias
 * (nunca {@code db/seed}) e um schema descartável por teste: aplica V1 e V900
 * e depois uma V2 nova, que fica abaixo da última aplicada.
 */
class FlywayOutOfOrderMigrationIT {

    private Flyway flyway(Path dir, String schema, boolean outOfOrder) {
        return Flyway.configure()
                .dataSource(SharedPostgis.jdbcUrl(), SharedPostgis.username(), SharedPostgis.password())
                .schemas(schema)
                .locations("filesystem:" + dir)
                .outOfOrder(outOfOrder)
                .load();
    }

    private void write(Path dir, String name, String sql) throws Exception {
        Files.writeString(dir.resolve(name), sql);
    }

    private void seedThenAddLowerVersion(Path dir, String schema) throws Exception {
        write(dir, "V1__base.sql", "CREATE TABLE t1 (id int);");
        write(dir, "V900__seed.sql", "CREATE TABLE seed900 (id int);");
        assertThat(flyway(dir, schema, false).migrate().migrationsExecuted).isEqualTo(2);
        write(dir, "V2__new_reference.sql", "CREATE TABLE t2 (id int);");
    }

    @Test
    void strictOrderRejectsMigrationBelowLatestApplied(@TempDir Path dir) throws Exception {
        String schema = "flyway_oo_strict";
        seedThenAddLowerVersion(dir, schema);
        assertThatThrownBy(() -> flyway(dir, schema, false).migrate())
                .isInstanceOf(FlywayValidateException.class)
                .hasMessageContaining("Detected resolved migration not applied to database");
    }

    @Test
    void outOfOrderAppliesMigrationBelowLatestApplied(@TempDir Path dir) throws Exception {
        String schema = "flyway_oo_relaxed";
        seedThenAddLowerVersion(dir, schema);
        assertThat(flyway(dir, schema, true).migrate().migrationsExecuted).isEqualTo(1);
    }
}
