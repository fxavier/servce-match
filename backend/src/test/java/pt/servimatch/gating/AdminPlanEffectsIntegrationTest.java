package pt.servimatch.gating;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.testsupport.ProviderOnboarding;
import pt.servimatch.testsupport.SharedPostgis;
import pt.servimatch.testsupport.SubscriptionFixtures;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * O que o ADMIN edita num plano tem efeito imediato nos módulos consumidores
 * (AC6, ADR-0019 D9/D20): o selo e o reforço de ranking saem da pesquisa, e um
 * limite baixado nunca corta o que o prestador já tem, só bloqueia novas
 * adições (422). O plano {@code premium} semeado é partilhado, por isso é
 * reposto no fim.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class AdminPlanEffectsIntegrationTest {

    private static final String PREMIUM = "premium";
    private static final String D1 = "MOZ.011.001";
    private static final String D2 = "MOZ.011.003";
    private static final String D3 = "MOZ.010.001";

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

    private record PlanRow(long price, String name, int boost, boolean badge, boolean active, Integer maxCategories, Integer maxAreas) {
    }

    private PlanRow snapshot;

    @BeforeEach
    void snapshotPremium() {
        snapshot = jdbcClient.sql("SELECT price_amount_cents, name, ranking_boost, has_badge, active, max_categories, max_areas "
                        + "FROM subscription_plan WHERE code = :code").param("code", PREMIUM)
                .query((rs, n) -> new PlanRow(rs.getLong(1), rs.getString(2), rs.getInt(3), rs.getBoolean(4), rs.getBoolean(5),
                        (Integer) rs.getObject(6), (Integer) rs.getObject(7))).single();
    }

    @AfterEach
    void restorePremium() {
        jdbcClient.sql("UPDATE subscription_plan SET price_amount_cents = :p, name = :n, ranking_boost = :b, has_badge = :h, "
                        + "active = :a, max_categories = :mc, max_areas = :ma WHERE code = :code")
                .param("p", snapshot.price()).param("n", snapshot.name()).param("b", snapshot.boost())
                .param("h", snapshot.badge()).param("a", snapshot.active())
                .param("mc", snapshot.maxCategories(), java.sql.Types.INTEGER)
                .param("ma", snapshot.maxAreas(), java.sql.Types.INTEGER).param("code", PREMIUM).update();
    }

    @Test
    void removingTheBadgeTakesEffectImmediatelyInSearchAndALoweredAreaLimitOnlyBlocksNewAdditions() throws Exception {
        ProviderOnboarding onboarding = new ProviderOnboarding(mockMvc, objectMapper);
        UUID categoryId = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO category (id, slug, name) VALUES (:id, :slug, 'Categoria Plano')")
                .param("id", categoryId).param("slug", "categoria-plano-" + categoryId).update();
        String providerSub = "kc-plan-effects-" + UUID.randomUUID();
        UUID providerId = onboarding.approvedProvider(providerSub, categoryId, D1, D2);
        UUID premiumPlanId = jdbcClient.sql("SELECT id FROM subscription_plan WHERE code = :c").param("c", PREMIUM)
                .query(UUID.class).single();
        SubscriptionFixtures.activate(subscriptionLifecycle, providerId, premiumPlanId);

        assertThat(premiumBadgeInSearch(categoryId, providerId)).as("premium com selo").isTrue();

        // O admin retira o selo e o reforço e baixa o limite de zonas para 1.
        putPlan("{\"name\":\"" + snapshot.name() + "\",\"price\":{\"amountCents\":" + snapshot.price() + ",\"currency\":\"MZN\"},"
                + "\"maxCategories\":null,\"maxAreas\":1,\"rankingBoost\":0,\"hasBadge\":false,\"active\":true}");

        assertThat(premiumBadgeInSearch(categoryId, providerId)).as("selo retirado, efeito imediato (AC6)").isFalse();

        // D20: guarda as 2 zonas que já tem; adicionar uma 3.ª é recusado.
        onboarding.putProfile(providerSub, categoryId, D1, D2).andExpect(status().isOk());
        onboarding.putProfile(providerSub, categoryId, D1, D2, D3).andExpect(status().isUnprocessableEntity());
    }

    private void putPlan(String json) throws Exception {
        mockMvc.perform(put("/v1/admin/subscription-plans/{code}", PREMIUM)
                        .with(ProviderOnboarding.adminJwt("kc-plan-effects-admin"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(PREMIUM));
    }

    private boolean premiumBadgeInSearch(UUID categoryId, UUID providerId) throws Exception {
        String body = mockMvc.perform(get("/v1/search/providers").param("categoryId", categoryId.toString()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        for (JsonNode item : objectMapper.readTree(body).get("items")) {
            if (item.get("id").asText().equals(providerId.toString())) {
                return item.get("premiumBadge").asBoolean();
            }
        }
        throw new AssertionError("prestador subscrito e aprovado deveria constar da pesquisa");
    }
}
