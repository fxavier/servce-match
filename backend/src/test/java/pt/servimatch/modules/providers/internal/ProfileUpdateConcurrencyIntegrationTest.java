package pt.servimatch.modules.providers.internal;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.providers.internal.web.UpdateProviderProfileRequest;
import pt.servimatch.testsupport.SharedPostgis;
import pt.servimatch.testsupport.SubscriptionFixtures;
import pt.servimatch.testsupport.TestDatabase;

import org.springframework.web.ErrorResponseException;

import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doAnswer;

/**
 * Issue #31: duas atualizações concorrentes do mesmo perfil, cada uma dentro do limite sozinha,
 * não podem somar-se acima dele.
 *
 * <p>Interleaving forçado, sem {@code sleep}: a thread 1 faz toda a validação e a substituição das
 * zonas (reduz de 3 para 2, com o limite entretanto baixado para 2), e fica parada (latch) mesmo
 * antes de {@code replacePortfolio}, com a redução ainda não confirmada. Só então arranca a thread 2. O teste espera, a consultar
 * {@code pg_stat_activity}, que a thread 2 fique à espera de um lock ({@code wait_event_type='Lock'})
 * ou termine — e só depois liberta a thread 1. A thread 2 pede para manter as 3
 * zonas (sozinha, aceite: nenhuma é adição). Sem o lock ({@code FOR NO KEY UPDATE}) no início, lê as contagens
 * antigas (3 zonas, nenhuma adição), só espera mais tarde, no {@code UPDATE} do perfil, e depois de
 * t1 confirmar repõe a terceira zona acima do limite.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.NONE)
@ActiveProfiles("requests-it")
class ProfileUpdateConcurrencyIntegrationTest {

    private static final String T1_THREAD = "profile-update-t1";

    @Autowired
    private ProvidersService service;

    @Autowired
    private JdbcClient jdbc;

    @Autowired
    private SubscriptionLifecycle lifecycle;

    private final JdbcClient monitor = TestDatabase.jdbcClient();

    @MockitoSpyBean
    private ProviderRepository repository;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void twoConcurrentUpdatesThatEachFitTheLimitNeverAddUpPastIt() throws Exception {
        CountDownLatch t1Paused = new CountDownLatch(1);
        CountDownLatch releaseT1 = new CountDownLatch(1);
        doAnswer(invocation -> {
            if (T1_THREAD.equals(Thread.currentThread().getName())) {
                t1Paused.countDown();
                if (!releaseT1.await(30, TimeUnit.SECONDS)) {
                    throw new IllegalStateException("t1 never released");
                }
            }
            return invocation.callRealMethod();
        }).when(repository).replacePortfolio(any(), any());

        UUID planId = TestDatabase.createPlan(jdbc, 1000);
        UUID providerId = TestDatabase.createProvider(jdbc);
        SubscriptionFixtures.activate(lifecycle, providerId, planId);
        // O prestador junta 3 zonas com o plano ilimitado; depois o admin baixa o limite para 2
        // (ADR-0019 D9): fica com excedente, que pode manter ou reduzir, mas não acrescentar.
        update(providerId, "MOZ.011.001", "MOZ.011.002", "MOZ.011.003");
        jdbc.sql("UPDATE subscription_plan SET max_areas = 2 WHERE id = :id").param("id", planId).update();

        try {
            CompletableFuture<Void> first = runNamed(T1_THREAD, () -> update(providerId, "MOZ.011.001", "MOZ.011.002"));
            assertThat(t1Paused.await(30, TimeUnit.SECONDS)).as("t1 reached the pause point").isTrue();
            CompletableFuture<Void> second = runNamed("profile-update-t2", () -> update(providerId, "MOZ.011.001", "MOZ.011.002", "MOZ.011.003"));

            // Espera determinista: t2 bloqueada num lock de linha, ou (sem lock) já terminada.
            long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(30);
            while (!second.isDone() && !waitingOnALock()) {
                assertThat(System.nanoTime()).as("t2 neither blocked nor finished").isLessThan(deadline);
                Thread.onSpinWait();
            }
            releaseT1.countDown();
            first.get(30, TimeUnit.SECONDS);
            // Sozinha, t2 (manter as 3 zonas já existentes) é aceite: nenhuma é adição. Depois de t1
            // (que reduziu para 2) já não é: a terceira volta a ser uma adição acima do limite.
            assertThatThrownBy(() -> second.get(30, TimeUnit.SECONDS))
                    .hasRootCauseInstanceOf(ErrorResponseException.class);

            Set<String> zones = Set.copyOf(jdbc.sql("SELECT region_code FROM provider_service_area WHERE provider_id = :id AND mode = 'ADMIN_REGION'")
                    .param("id", providerId).query(String.class).list());
            assertThat(zones).as("zones after both updates (limit 2)").containsExactlyInAnyOrder("MOZ.011.001", "MOZ.011.002");
        } finally {
            releaseT1.countDown();
            jdbc.sql("DELETE FROM subscription WHERE plan_id = :id").param("id", planId).update();
            jdbc.sql("DELETE FROM subscription_plan WHERE id = :id").param("id", planId).update();
        }
    }

    private void update(UUID providerId, String... regions) {
        service.updateMyProfile(providerId, new UpdateProviderProfileRequest("H", "", List.of(), List.of(regions), List.of()));
    }

    private boolean waitingOnALock() {
        // Ligação própria: o pool da aplicação (2 ligações) está inteiro nas duas threads do teste.
        return monitor.sql("SELECT count(*) FROM pg_stat_activity WHERE wait_event_type = 'Lock' AND datname = current_database() AND query ILIKE '%provider_profile%'")
                .query(Long.class).single() > 0;
    }

    private static CompletableFuture<Void> runNamed(String name, Runnable task) {
        CompletableFuture<Void> future = new CompletableFuture<>();
        AtomicReference<Throwable> failure = new AtomicReference<>();
        Thread thread = new Thread(() -> {
            try {
                task.run();
                future.complete(null);
            } catch (Throwable t) {
                failure.set(t);
                future.completeExceptionally(t);
            }
        }, name);
        thread.start();
        return future;
    }
}
