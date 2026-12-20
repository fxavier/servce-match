package pt.servimatch.gating;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.testsupport.ProviderOnboarding;
import pt.servimatch.testsupport.SharedPostgis;
import pt.servimatch.testsupport.SubscriptionFixtures;

import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * O período de graça concede visibilidade e o seu fim retira-a (ADR-0018 D13 —
 * invariante de segurança, CLAUDE.md §4): resolve-se <b>na leitura</b>, sem
 * depender de o {@code GraceExpiryJob} ter corrido (falha fechada). Atravessa
 * {@code billing} (estado), {@code providers} (inbox), {@code search} e
 * {@code matching}.
 *
 * <p>O estado é levado pelo caminho de produção: {@code createPending +
 * confirmPayment} ({@code ACTIVE}) e {@code beginCharge} ({@code ACTIVE →
 * PAST_DUE} com {@code grace_ends_at = fim do período + 3 dias}); a única
 * escrita direta é a de <em>tempo</em> (recuar o período), com intervalos
 * explícitos em SQL — nunca do estado, nem de {@code grace_ends_at}.
 * Distritos: {@code MOZ.011.001} (KaMpfumo) e {@code MOZ.011.003} (KaMaxaqueni).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class GraceVisibilityAcrossModulesIntegrationTest {

    private static final String KAMPFUMO = "MOZ.011.001";
    private static final String KAMAXAQUENI = "MOZ.011.003";
    private static final String PROVINCE = "MZ-MPM";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcClient jdbcClient;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private SubscriptionLifecycle subscriptionLifecycle;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void activeInPeriodProviderIsSearchableAndReceivesRequestsInItsDistrictOnly() throws Exception {
        Scenario scenario = scenario();
        SubscriptionFixtures.activate(subscriptionLifecycle, jdbcClient, scenario.providerId());

        assertVisible(scenario, true);
        assertThat(inboxIds(scenario))
                .as("o pedido no distrito coberto chega ao prestador; o pedido noutro distrito (AC1) não")
                .contains(scenario.requestInCoveredDistrict().toString())
                .doesNotContain(scenario.requestInOtherDistrict().toString());
    }

    @Test
    void pastDueProviderWithinTheGracePeriodStaysVisible() throws Exception {
        Scenario scenario = scenario();
        SubscriptionFixtures.activate(subscriptionLifecycle, jdbcClient, scenario.providerId());
        endPeriodAndOpenRenewalCycle(scenario.providerId(), "1 hour");

        var subscription = subscriptionLifecycle.findByProvider(scenario.providerId()).orElseThrow();
        assertThat(subscription.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(subscription.graceEndsAt()).as("a graça vem de billing.beginCharge, não do teste")
                .isAfter(Instant.now());

        assertVisible(scenario, true);
    }

    @Test
    void pastDueProviderWhoseGraceEndedIsHiddenEvenIfTheCancellationJobHasNotRun() throws Exception {
        Scenario scenario = scenario();
        SubscriptionFixtures.activate(subscriptionLifecycle, jdbcClient, scenario.providerId());
        // Período terminou há 4 dias: o beginCharge de produção fixa grace_ends_at = fim + 3 dias = ontem.
        endPeriodAndOpenRenewalCycle(scenario.providerId(), "4 days");

        var subscription = subscriptionLifecycle.findByProvider(scenario.providerId()).orElseThrow();
        assertThat(subscription.status()).as("o job ainda não correu").isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(subscription.graceEndsAt()).isBefore(Instant.now());

        assertVisible(scenario, false);
    }

    // ---------------------------------------------------------------- Helpers

    private record Scenario(UUID providerId, String providerSub, UUID categoryId,
                            UUID requestInCoveredDistrict, UUID requestInOtherDistrict) {
    }

    private Scenario scenario() throws Exception {
        ProviderOnboarding onboarding = new ProviderOnboarding(mockMvc, objectMapper);
        UUID categoryId = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO category (id, slug, name) VALUES (:id, :slug, 'Categoria Graça')")
                .param("id", categoryId).param("slug", "categoria-graca-" + categoryId).update();
        String providerSub = "kc-grace-prov-" + UUID.randomUUID();
        UUID providerId = onboarding.approvedProvider(providerSub, categoryId, KAMPFUMO);
        UUID covered = onboarding.publishedRequest("kc-grace-cust-" + UUID.randomUUID(), categoryId, KAMPFUMO, PROVINCE);
        UUID other = onboarding.publishedRequest("kc-grace-cust-" + UUID.randomUUID(), categoryId, KAMAXAQUENI, PROVINCE);
        return new Scenario(providerId, providerSub, categoryId, covered, other);
    }

    /** Recua o período para ter terminado há {@code ago} (escrita de tempo) e abre o ciclo de renovação por produção. */
    private void endPeriodAndOpenRenewalCycle(UUID providerId, String ago) {
        var subscription = subscriptionLifecycle.findByProvider(providerId).orElseThrow();
        jdbcClient.sql("UPDATE subscription SET current_period_start = now() - interval '" + ago + "' - interval '1 month', "
                        + "current_period_end = now() - interval '" + ago + "' WHERE id = :id")
                .param("id", subscription.id()).update();
        // Com a graça já esgotada o bilhete é vazio (não há push a enviar); o ciclo abre-se na mesma.
        subscriptionLifecycle.beginCharge(subscription.id(), Instant.now());
    }

    private void assertVisible(Scenario scenario, boolean visible) throws Exception {
        boolean inSearch = searchIds(scenario).contains(scenario.providerId().toString());
        assertThat(inSearch).as("GET /v1/search/providers?regionCode=" + KAMPFUMO).isEqualTo(visible);
        int inboxStatus = mockMvc.perform(get("/v1/providers/me/requests").with(ProviderOnboarding.providerJwt(scenario.providerSub())))
                .andReturn().getResponse().getStatus();
        if (visible) {
            assertThat(inboxStatus).isEqualTo(200);
            assertThat(inboxIds(scenario)).contains(scenario.requestInCoveredDistrict().toString());
        } else {
            assertThat(inboxStatus).as("inbox negada sem elegibilidade").isEqualTo(403);
        }
    }

    private java.util.List<String> searchIds(Scenario scenario) throws Exception {
        String body = mockMvc.perform(get("/v1/search/providers")
                        .param("categoryId", scenario.categoryId().toString())
                        .param("regionCode", KAMPFUMO))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        java.util.List<String> ids = new java.util.ArrayList<>();
        for (JsonNode item : objectMapper.readTree(body).get("items")) {
            ids.add(item.get("id").asText());
        }
        return ids;
    }

    private java.util.List<String> inboxIds(Scenario scenario) throws Exception {
        String body = mockMvc.perform(get("/v1/providers/me/requests").with(ProviderOnboarding.providerJwt(scenario.providerSub())))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        java.util.List<String> ids = new java.util.ArrayList<>();
        for (JsonNode item : objectMapper.readTree(body).get("items")) {
            ids.add(item.get("id").asText());
        }
        return ids;
    }
}
