package pt.servimatch.modules.payments;

import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;
import pt.servimatch.testsupport.SharedPostgis;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** {@code /v1/admin/subscription-plans} ponta a ponta (AC4/AC6 do run mozambique-market). */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles({"payments-it", "test"})
class AdminSubscriptionPlanControllerIntegrationTest {

    private static final String PREMIUM = "premium";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcClient jdbcClient;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
        registry.add("IMALIWAY_BASE_URL", () -> "http://localhost:1/api/v2");
        registry.add("IMALIWAY_CLIENT_ID", () -> "client-test");
        registry.add("IMALIWAY_API_KEY", () -> "placeholder-credential-for-tests");
        registry.add("IMALIWAY_PUBLIC_KEY", () -> "-----BEGIN PUBLIC KEY-----\nAA==\n-----END PUBLIC KEY-----");
        registry.add("IMALIWAY_STORE_ACCOUNT", () -> "123456789");
        registry.add("IMALIWAY_WEBHOOK_SECRET", () -> "placeholder-hmac-key-for-admin-plan-tests");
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

    /** Os planos semeados são partilhados com os outros testes: repõe-se o estado original. */
    @AfterEach
    void restorePremium() {
        jdbcClient.sql("UPDATE subscription_plan SET price_amount_cents = :p, name = :n, ranking_boost = :b, has_badge = :h, "
                        + "active = :a, max_categories = :mc, max_areas = :ma WHERE code = :code")
                .param("p", snapshot.price()).param("n", snapshot.name()).param("b", snapshot.boost())
                .param("h", snapshot.badge()).param("a", snapshot.active())
                .param("mc", snapshot.maxCategories(), java.sql.Types.INTEGER)
                .param("ma", snapshot.maxAreas(), java.sql.Types.INTEGER).param("code", PREMIUM).update();
    }

    private static RequestPostProcessor as(String role) {
        return jwt().jwt(b -> b.subject("kc-admin-plans-" + role)).authorities(new SimpleGrantedAuthority("ROLE_" + role));
    }

    private static String body(String name, String price, boolean hasBadge, int boost, boolean active) {
        return "{\"name\":\"" + name + "\",\"price\":" + price + ",\"maxCategories\":null,\"maxAreas\":7,"
                + "\"rankingBoost\":" + boost + ",\"hasBadge\":" + hasBadge + ",\"active\":" + active + "}";
    }

    private static final String MZN_3000 = "{\"amountCents\":300000,\"currency\":\"MZN\"}";

    private void putAs(RequestPostProcessor who, String code, String json, int expectedStatus) throws Exception {
        mockMvc.perform(put("/v1/admin/subscription-plans/" + code).with(who)
                .contentType(MediaType.APPLICATION_JSON).content(json)).andExpect(status().is(expectedStatus));
    }

    @Test
    void adminListsAllPlansIncludingInactive() throws Exception {
        jdbcClient.sql("UPDATE subscription_plan SET active = false WHERE code = :c").param("c", PREMIUM).update();

        mockMvc.perform(get("/v1/admin/subscription-plans").with(as("ADMIN")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.code=='premium')].active").value(false))
                .andExpect(jsonPath("$[?(@.code=='starter')]").isNotEmpty())
                .andExpect(jsonPath("$[?(@.code=='professional')]").isNotEmpty());
    }

    @Test
    void adminUpdatesPlanAndGetsContractShape() throws Exception {
        long auditBefore = premiumAuditRows();
        String response = mockMvc.perform(put("/v1/admin/subscription-plans/" + PREMIUM).with(as("ADMIN"))
                        .contentType(MediaType.APPLICATION_JSON).content(body("Premium Plus", MZN_3000, true, 40, true)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(PREMIUM))
                .andExpect(jsonPath("$.name").value("Premium Plus"))
                .andExpect(jsonPath("$.price.amountCents").value(300000))
                .andExpect(jsonPath("$.price.currency").value("MZN"))
                .andExpect(jsonPath("$.interval").exists())
                .andExpect(jsonPath("$.maxCategories").isEmpty())
                .andExpect(jsonPath("$.maxAreas").value(7))
                .andExpect(jsonPath("$.rankingBoost").value(40))
                .andExpect(jsonPath("$.hasBadge").value(true))
                .andExpect(jsonPath("$.active").value(true))
                .andReturn().getResponse().getContentAsString();
        UUID id = UUID.fromString(JsonPath.read(response, "$.id"));

        assertThat(premiumAuditRows()).isEqualTo(auditBefore + 1);
        UUID actor = jdbcClient.sql("SELECT actor_id FROM audit_log WHERE target_id = :id ORDER BY created_at DESC LIMIT 1")
                .param("id", id).query(UUID.class).single();
        UUID adminUser = jdbcClient.sql("SELECT id FROM users WHERE keycloak_sub = 'kc-admin-plans-ADMIN'")
                .query(UUID.class).single();
        assertThat(actor).isEqualTo(adminUser);
    }

    private long premiumAuditRows() {
        return jdbcClient.sql("SELECT count(*) FROM audit_log WHERE action = 'subscription_plan.updated' "
                + "AND target_id = (SELECT id FROM subscription_plan WHERE code = 'premium')").query(Long.class).single();
    }

    @Test
    void nonAdminsAreForbiddenOnBothEndpointsAndAnonymousIs401() throws Exception {
        for (String role : new String[] {"CUSTOMER", "PROVIDER"}) {
            mockMvc.perform(get("/v1/admin/subscription-plans").with(as(role))).andExpect(status().isForbidden());
            putAs(as(role), PREMIUM, body("X", MZN_3000, true, 1, true), 403);
            // 403 igual para um código inexistente: não revela se o plano existe.
            putAs(as(role), "nope", body("X", MZN_3000, true, 1, true), 403);
        }
        mockMvc.perform(get("/v1/admin/subscription-plans")).andExpect(status().isUnauthorized());
        mockMvc.perform(put("/v1/admin/subscription-plans/" + PREMIUM)
                .contentType(MediaType.APPLICATION_JSON).content(body("X", MZN_3000, true, 1, true)))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void invalidBodiesAreProblemDetails400AndChangeNothing() throws Exception {
        String[] invalid = {
                body("X", "{\"amountCents\":999,\"currency\":\"MZN\"}", true, 1, true),
                body("X", "{\"amountCents\":300000,\"currency\":\"EUR\"}", true, 1, true),
                body("X", MZN_3000, true, 101, true),
                body("X", MZN_3000, true, -1, true),
                body("", MZN_3000, true, 1, true),
                body("X", MZN_3000, true, 1, true).replace(",\"active\":true", ""),
                body("X", MZN_3000, true, 1, true).replace("\"maxAreas\":7", "\"maxAreas\":0"),
                // chave ausente != null explícito: ausente nunca vira "ilimitado"
                body("X", MZN_3000, true, 1, true).replace("\"maxCategories\":null,", ""),
                body("X", MZN_3000, true, 1, true).replace("\"maxAreas\":7,", ""),
                body("X", MZN_3000, true, 1, true).replace("\"maxAreas\":7", "\"maxAreas\":\"7\""),
        };
        for (String json : invalid) {
            mockMvc.perform(put("/v1/admin/subscription-plans/" + PREMIUM).with(as("ADMIN"))
                            .contentType(MediaType.APPLICATION_JSON).content(json))
                    .andExpect(status().isBadRequest())
                    .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
        }
        Long price = jdbcClient.sql("SELECT price_amount_cents FROM subscription_plan WHERE code = :c")
                .param("c", PREMIUM).query(Long.class).single();
        assertThat(price).isEqualTo(snapshot.price());
    }

    @Test
    void explicitNullLimitsAreAcceptedAsUnlimited() throws Exception {
        mockMvc.perform(put("/v1/admin/subscription-plans/" + PREMIUM).with(as("ADMIN"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body("X", MZN_3000, true, 1, true).replace("\"maxAreas\":7", "\"maxAreas\":null")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.maxCategories").isEmpty())
                .andExpect(jsonPath("$.maxAreas").isEmpty());
    }

    @Test
    void unknownCodeIs404ProblemDetails() throws Exception {
        mockMvc.perform(put("/v1/admin/subscription-plans/nope").with(as("ADMIN"))
                        .contentType(MediaType.APPLICATION_JSON).content(body("X", MZN_3000, true, 1, true)))
                .andExpect(status().isNotFound())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
    }

    @Test
    void badgeAndBoostEditsShowInThePublicListImmediately() throws Exception {
        putAs(as("ADMIN"), PREMIUM, body("Premium", MZN_3000, false, 0, true), 200);

        mockMvc.perform(get("/v1/subscription-plans"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.code=='premium')].hasBadge").value(false))
                .andExpect(jsonPath("$[?(@.code=='premium')].rankingBoost").value(0))
                .andExpect(jsonPath("$[?(@.code=='premium')].price.amountCents").value(300000));
    }
}
