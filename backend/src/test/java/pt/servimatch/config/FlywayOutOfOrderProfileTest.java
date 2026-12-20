package pt.servimatch.config;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.ConfigDataApplicationContextInitializer;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * #52: {@code spring.flyway.out-of-order} só pode ser {@code true} nos perfis
 * que acrescentam {@code db/seed} (V900+); em produção e por omissão tem de
 * ser {@code false}. Lê os YAML reais de {@code src/main/resources} (os
 * recursos de teste sombreiam o {@code application.yml} principal no
 * classpath, por isso aponta-se {@code spring.config.location} ao diretório).
 */
class FlywayOutOfOrderProfileTest {

    private static final String KEY = "spring.flyway.out-of-order";

    private final ApplicationContextRunner runner = new ApplicationContextRunner()
            .withInitializer(new ConfigDataApplicationContextInitializer());

    private boolean outOfOrder(String... extra) {
        boolean[] result = new boolean[1];
        String[] props = new String[extra.length + 1];
        props[0] = "spring.config.location=file:src/main/resources/";
        System.arraycopy(extra, 0, props, 1, extra.length);
        runner.withPropertyValues(props).run(ctx -> result[0] =
                ctx.getEnvironment().getProperty(KEY, Boolean.class, false));
        return result[0];
    }

    @Test
    void defaultWithoutProfileIsStrictOrder() {
        assertThat(outOfOrder()).isFalse();
    }

    @Test
    void prodProfileIsStrictOrder() {
        assertThat(outOfOrder("spring.profiles.active=prod", "DB_PASSWORD=x", "UPLOADS_S3_SECRET_KEY=x")).isFalse();
    }

    @Test
    void localProfileAllowsOutOfOrder() {
        assertThat(outOfOrder("spring.profiles.active=local")).isTrue();
    }

    @Test
    void devProfileAllowsOutOfOrder() {
        assertThat(outOfOrder("spring.profiles.active=dev")).isTrue();
    }

    @Test
    void localProfileActuallyAddsSeedLocationsWhereFlagIsSet() {
        runner.withPropertyValues("spring.config.location=file:src/main/resources/", "spring.profiles.active=local")
                .run(ctx -> assertThat(ctx.getEnvironment().getProperty("spring.flyway.locations"))
                        .contains("db/seed"));
    }
}
