package pt.servimatch.modules.providers;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.RequestPostProcessor;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.testsupport.SharedPostgis;
import pt.servimatch.testsupport.SubscriptionFixtures;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * AC6 / ADR-0019 D9 / ledger D20: {@code max_areas} e {@code max_categories}
 * aplicam-se a todos os subscritores, de imediato, mas só a novas adições —
 * baixar o limite nunca corta o que o prestador já tem.
 *
 * <p>A subscrição {@code ACTIVE} é inserida por SQL como atalho de setup; a
 * transição que a produz está coberta em
 * {@code pt.servimatch.modules.payments.PaymentsApiIntegrationTest} e
 * {@code SubscriptionRenewalCycleTest}. O limite baixado por
 * {@code UPDATE subscription_plan} reproduz o efeito do endpoint admin de
 * edição de planos (testado em billing/payments).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class PlanLimitsOnAdditionsIntegrationTest {

    private static final String D1 = "MOZ.011.001";
    private static final String D2 = "MOZ.011.002";
    private static final String D3 = "MOZ.011.003";
    private static final String D4 = "MOZ.011.004";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcClient jdbcClient;

    @Autowired
    private SubscriptionLifecycle lifecycle;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void loweringTheLimitKeepsExistingZonesAndOnlyBlocksNewOnes() throws Exception {
        String sub = "kc-limits-" + UUID.randomUUID();
        insertUser(sub);
        // Provisiona o perfil sem adições (não excede nenhum limite).
        putZones(sub).andExpect(status().isOk());

        UUID planId = TestDatabase.createPlan(jdbcClient, 1000);
        UUID providerId = jdbcClient.sql("SELECT pp.id FROM provider_profile pp JOIN users u ON u.id = pp.user_id WHERE u.keycloak_sub = :s")
                .param("s", sub).query(UUID.class).single();
        jdbcClient.sql("""
                        INSERT INTO subscription (provider_id, plan_id, status, agreed_amount_cents, agreed_currency, current_period_start, current_period_end)
                        VALUES (:p, :plan, 'ACTIVE', 1000, 'MZN', now(), now() + interval '30 days')
                        """)
                .param("p", providerId).param("plan", planId).update();

        // Plano ilimitado (max_areas NULL): juntar zonas é permitido.
        putZones(sub, D1, D2, D3).andExpect(status().isOk());
        putZones(sub, D1, D2, D3, D4).andExpect(status().isOk());

        // O admin baixa o limite para 2: efeito imediato, nada é cortado.
        setMaxAreas(planId, 2);
        putZones(sub, D1, D2, D3, D4).andExpect(status().isOk())
                .andExpect(jsonPath("$.zones.length()").value(4));

        // Mas nenhuma adição nova; uma troca (remover uma, juntar outra) também é adição.
        putZones(sub, D1, D2, D3, D4, "MOZ.011.005").andExpect(status().isUnprocessableEntity());
        putZones(sub, D1, D2, D3, "MOZ.011.005").andExpect(status().isUnprocessableEntity());

        // Reduzir é sempre possível.
        putZones(sub, D1, D2).andExpect(status().isOk())
                .andExpect(jsonPath("$.zones.length()").value(2));

        // Já no limite: voltar a juntar uma zona nova é recusado com 422 (e não persiste nada).
        putZones(sub, D1, D2, D3).andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.detail").value("O plano permite no máximo 2 zonas."));
        putZones(sub, D1, D2).andExpect(status().isOk());
    }

    /** D32: sem subscrição aplica-se o limite mais restritivo dos planos ativos; não dá para acumular e depois subscrever o mais barato. */
    @Test
    void withoutASubscriptionTheMostRestrictiveActivePlanLimitBlocksAdditions() throws Exception {
        UUID restrictivePlan = TestDatabase.createPlan(jdbcClient, 1000);
        setMaxAreas(restrictivePlan, 1);
        try {
            String sub = "kc-limits-unsub-" + UUID.randomUUID();
            insertUser(sub);

            putZones(sub, D1, D2).andExpect(status().isUnprocessableEntity());
            putZones(sub, D1).andExpect(status().isOk());
        } finally {
            jdbcClient.sql("DELETE FROM subscription_plan WHERE id = :id").param("id", restrictivePlan).update();
        }
    }

    /** D32 (emenda): uma subscrição PENDING (não paga) num plano ilimitado não levanta o limite. */
    @Test
    void aPendingSubscriptionOnAnUnlimitedPlanDoesNotLiftTheLimit() throws Exception {
        UUID restrictivePlan = TestDatabase.createPlan(jdbcClient, 1000);
        setMaxAreas(restrictivePlan, 1);
        UUID unlimitedPlan = TestDatabase.createPlan(jdbcClient, 1000);
        String sub = "kc-limits-pending-" + UUID.randomUUID();
        insertUser(sub);
        try {
            putZones(sub).andExpect(status().isOk());
            UUID providerId = jdbcClient.sql("SELECT pp.id FROM provider_profile pp JOIN users u ON u.id = pp.user_id WHERE u.keycloak_sub = :s")
                    .param("s", sub).query(UUID.class).single();
            jdbcClient.sql("""
                            INSERT INTO subscription (provider_id, plan_id, status, agreed_amount_cents, agreed_currency)
                            VALUES (:p, :plan, 'PENDING', 1000, 'MZN')
                            """)
                    .param("p", providerId).param("plan", unlimitedPlan).update();

            putZones(sub, D1, D2).andExpect(status().isUnprocessableEntity());
        } finally {
            jdbcClient.sql("DELETE FROM subscription WHERE plan_id = :id").param("id", unlimitedPlan).update();
            jdbcClient.sql("DELETE FROM subscription_plan WHERE id IN (:a, :b)").param("a", restrictivePlan).param("b", unlimitedPlan).update();
        }
    }

    /** D32: PAST_DUE dentro do período de graça continua a definir o plano (ilimitado, aqui). */
    @Test
    void pastDueInsideGraceStillAppliesItsOwnPlan() throws Exception {
        UUID restrictivePlan = TestDatabase.createPlan(jdbcClient, 1000);
        setMaxAreas(restrictivePlan, 1);
        UUID unlimitedPlan = TestDatabase.createPlan(jdbcClient, 1000);
        String sub = "kc-limits-grace-" + UUID.randomUUID();
        insertUser(sub);
        try {
            putZones(sub).andExpect(status().isOk());
            Subscription pastDue = pastDue(providerIdOf(sub), unlimitedPlan, Duration.ofHours(1));
            assertThat(pastDue.graceEndsAt()).isAfter(Instant.now());

            putZones(sub, D1, D2).andExpect(status().isOk());
        } finally {
            deletePlans(restrictivePlan, unlimitedPlan);
        }
    }

    /** D32 (emenda, F1): PAST_DUE fora da graça, mesmo antes do job de cancelamento, cai no limite mais restritivo. */
    @Test
    void pastDuePastGraceFallsBackToTheMostRestrictiveActivePlan() throws Exception {
        UUID restrictivePlan = TestDatabase.createPlan(jdbcClient, 1000);
        setMaxAreas(restrictivePlan, 1);
        UUID unlimitedPlan = TestDatabase.createPlan(jdbcClient, 1000);
        String sub = "kc-limits-pastgrace-" + UUID.randomUUID();
        insertUser(sub);
        try {
            putZones(sub).andExpect(status().isOk());
            Subscription pastDue = pastDue(providerIdOf(sub), unlimitedPlan, Duration.ofDays(5));
            assertThat(pastDue.graceEndsAt()).isBefore(Instant.now());

            putZones(sub, D1, D2).andExpect(status().isUnprocessableEntity());
            putZones(sub, D1).andExpect(status().isOk());
        } finally {
            deletePlans(restrictivePlan, unlimitedPlan);
        }
    }

    /** PENDING -> ACTIVE -> PAST_DUE pelo caminho de produção de billing; o período terminou há {@code endedAgo}. */
    private Subscription pastDue(UUID providerId, UUID planId, Duration endedAgo) {
        Subscription pending = lifecycle.createPending(providerId, planId,
                new PayerAccount(Msisdn.parse("+258840000013"), MobileWallet.MPESA), SubscriptionFixtures.NO_LIVE_PUSH);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        SubscriptionFixtures.confirm(lifecycle, pending.id(), null, paidAt);
        Subscription ended = lifecycle.findById(pending.id()).orElseThrow();
        lifecycle.beginCharge(ended.id(), endedAgo.toDays() >= 1 ? ended.currentPeriodEnd().plusSeconds(1) : Instant.now());
        Subscription result = lifecycle.findById(ended.id()).orElseThrow();
        assertThat(result.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        return result;
    }

    private UUID providerIdOf(String sub) {
        return jdbcClient.sql("SELECT pp.id FROM provider_profile pp JOIN users u ON u.id = pp.user_id WHERE u.keycloak_sub = :s")
                .param("s", sub).query(UUID.class).single();
    }

    private void deletePlans(UUID a, UUID b) {
        jdbcClient.sql("DELETE FROM subscription WHERE plan_id IN (:a, :b)").param("a", a).param("b", b).update();
        jdbcClient.sql("DELETE FROM subscription_plan WHERE id IN (:a, :b)").param("a", a).param("b", b).update();
    }

    /**
     * D32: sem nenhum plano ativo as adições ficam bloqueadas, com 422 e a mensagem própria
     * ("Não há planos ativos"), distinta da do limite de plano. Os planos são repostos
     * exatamente como estavam (id a id) no {@code finally}.
     */
    @Test
    void withNoActivePlanAddingACategoryIsRefusedWithTheNoActivePlansMessage() throws Exception {
        UUID categoryId = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO category (id, slug, name) VALUES (:id, :slug, 'Categoria Sem Planos')")
                .param("id", categoryId).param("slug", "sem-planos-" + categoryId).update();
        String sub = "kc-limits-noplans-" + UUID.randomUUID();
        insertUser(sub);
        Map<UUID, Boolean> originalActive = new HashMap<>();
        jdbcClient.sql("SELECT id, active FROM subscription_plan").query((rs, i) -> {
            originalActive.put(rs.getObject("id", UUID.class), rs.getBoolean("active"));
            return null;
        }).list();
        try {
            jdbcClient.sql("UPDATE subscription_plan SET active = false").update();

            putCategories(sub, categoryId).andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/validation"))
                    .andExpect(jsonPath("$.detail").value("Não há planos ativos; não é possível acrescentar categorias."));
        } finally {
            originalActive.forEach((id, active) -> jdbcClient.sql("UPDATE subscription_plan SET active = :a WHERE id = :id")
                    .param("a", active).param("id", id).update());
            jdbcClient.sql("DELETE FROM category WHERE id = :id").param("id", categoryId).update();
        }
    }

    private void setMaxAreas(UUID planId, int max) {
        jdbcClient.sql("UPDATE subscription_plan SET max_areas = :m WHERE id = :id")
                .param("m", max).param("id", planId).update();
    }

    private ResultActions putZones(String sub, String... codes) throws Exception {
        String regions = Stream.of(codes).map(c -> "\"" + c + "\"").collect(Collectors.joining(","));
        return mockMvc.perform(put("/v1/providers/me")
                .with(providerJwt(sub))
                .contentType("application/json")
                .content("{\"headline\":\"H\",\"bio\":\"\",\"categoryIds\":[],\"regionCodes\":[" + regions + "],\"portfolioImageIds\":[]}"));
    }

    private ResultActions putCategories(String sub, UUID categoryId) throws Exception {
        return mockMvc.perform(put("/v1/providers/me")
                .with(providerJwt(sub))
                .contentType("application/json")
                .content("{\"headline\":\"H\",\"bio\":\"\",\"categoryIds\":[\"" + categoryId + "\"],\"regionCodes\":[],\"portfolioImageIds\":[]}"));
    }

    private void insertUser(String sub) {
        jdbcClient.sql("""
                        INSERT INTO users (id, keycloak_sub, email, display_name)
                        VALUES (:id, :sub, :email, 'Utilizador de teste')
                        """)
                .param("id", UUID.randomUUID()).param("sub", sub).param("email", sub + "@example.test").update();
    }

    private static RequestPostProcessor providerJwt(String subject) {
        return jwt().jwt(b -> b.subject(subject)).authorities(new SimpleGrantedAuthority("ROLE_PROVIDER"));
    }
}
