package pt.servimatch.platform;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import pt.servimatch.testsupport.ProviderOnboarding;
import pt.servimatch.testsupport.SharedPostgis;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Regras transversais da plataforma, com a cadeia de segurança e o Jackson
 * reais: {@code /v1/admin/**} exige ADMIN ao nível do URL (AC4) e o
 * desserializador rejeita decimais em campos inteiros — também {@code 1000.0}
 * (ADR-0019: dinheiro é inteiro em centavos).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class AdminUrlAccessAndStrictJsonIntegrationTest {

    private static final String PLAN_URL = "/v1/admin/subscription-plans/premium";

    @Autowired
    private MockMvc mockMvc;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void regionsArePublicButAdminPlansRequireAuthenticationAndTheAdminRole() throws Exception {
        mockMvc.perform(get("/v1/regions")).andExpect(status().isOk());
        mockMvc.perform(get("/v1/admin/subscription-plans")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/v1/admin/subscription-plans").with(ProviderOnboarding.providerJwt("kc-url-provider")))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/v1/admin/subscription-plans").with(ProviderOnboarding.customerJwt("kc-url-customer")))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/v1/admin/subscription-plans").with(ProviderOnboarding.adminJwt("kc-url-admin")))
                .andExpect(status().isOk());
    }

    @Test
    void theAdminRoleIsCheckedBeforeTheBodyIsValidated() throws Exception {
        // Corpo inválido por um não-ADMIN: 403 (nunca 400, que revelaria as regras de validação).
        mockMvc.perform(put(PLAN_URL).with(ProviderOnboarding.providerJwt("kc-url-provider"))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"amountCents\":1.5}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(put(PLAN_URL).contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void decimalsAreRejectedInIntegerFieldsEvenWhenTheyHaveNoFractionalPart() throws Exception {
        for (String amount : new String[]{"100000.0", "100000.5"}) {
            mockMvc.perform(put(PLAN_URL).with(ProviderOnboarding.adminJwt("kc-url-admin"))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"name\":\"Premium\",\"price\":{\"amountCents\":" + amount + ",\"currency\":\"MZN\"},"
                                    + "\"maxCategories\":null,\"maxAreas\":null,\"rankingBoost\":10,\"hasBadge\":true,\"active\":true}"))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/validation"));
        }
        mockMvc.perform(put(PLAN_URL).with(ProviderOnboarding.adminJwt("kc-url-admin"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Premium\",\"price\":{\"amountCents\":100000,\"currency\":\"MZN\"},"
                                + "\"maxCategories\":null,\"maxAreas\":null,\"rankingBoost\":10.0,\"hasBadge\":true,\"active\":true}"))
                .andExpect(status().isBadRequest());
    }
}
