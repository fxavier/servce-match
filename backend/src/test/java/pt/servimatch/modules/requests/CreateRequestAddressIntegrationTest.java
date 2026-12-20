package pt.servimatch.modules.requests;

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

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * {@code POST /v1/requests} com morada moçambicana (ADR-0017 D2): o distrito
 * (P-code) é validado contra o catálogo, a província deriva-se dele e o
 * código postal já não faz parte da API.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class CreateRequestAddressIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcClient jdbcClient;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void validDistrictCreatesTheRequestAndDerivesTheProvince() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"regionCode\":\"MOZ.011.001\""))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.address.regionCode").value("MOZ.011.001"))
                .andExpect(jsonPath("$.address.provinceCode").value("MZ-MPM"))
                .andExpect(jsonPath("$.address.country").value("MZ"));
    }

    @Test
    void unknownDistrictIsABadRequestProblemDetail() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"regionCode\":\"MOZ.999.999\""))
                .andExpect(status().isBadRequest())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
    }

    @Test
    void provinceThatDoesNotMatchTheDistrictIsABadRequest() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"regionCode\":\"MOZ.011.001\",\"provinceCode\":\"MZ-N\""))
                .andExpect(status().isBadRequest())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
    }

    @Test
    void missingDistrictIsABadRequest() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"provinceCode\":\"MZ-MPM\""))
                .andExpect(status().isBadRequest());
    }

    @Test
    void countryOtherThanMozambiqueIsABadRequest() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"regionCode\":\"MOZ.011.001\",\"country\":\"PT\""))
                .andExpect(status().isBadRequest());
    }

    /** O Jackson global ignora propriedades desconhecidas: {@code postalCode} enviado por um cliente antigo é descartado e nunca devolvido. */
    @Test
    void postalCodeSentByAnOldClientIsIgnoredAndNeverReturned() throws Exception {
        String sub = newCustomer();
        mockMvc.perform(create(sub, "\"regionCode\":\"MOZ.011.001\",\"postalCode\":\"1000-001\""))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.address.postalCode").doesNotExist());
    }

    private org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder create(String sub, String addressExtras) {
        UUID categoryId = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO category (id, slug, name) VALUES (:id, :slug, 'Categoria Teste')")
                .param("id", categoryId).param("slug", "categoria-teste-" + categoryId).update();
        String body = """
                {"categoryId":"%s","title":"Fuga de água na cozinha",
                 "address":{"line1":"Rua Teste","city":"Maputo",%s}}
                """.formatted(categoryId, addressExtras);
        return post("/v1/requests").with(customerJwt(sub)).contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String newCustomer() {
        String sub = "kc-create-addr-it-" + UUID.randomUUID();
        jdbcClient.sql("""
                        INSERT INTO users (id, keycloak_sub, email, display_name)
                        VALUES (:id, :sub, :email, 'Utilizador de teste')
                        """)
                .param("id", UUID.randomUUID()).param("sub", sub).param("email", sub + "@example.test").update();
        return sub;
    }

    private static RequestPostProcessor customerJwt(String subject) {
        return jwt().jwt(b -> b.subject(subject)).authorities(new SimpleGrantedAuthority("ROLE_CUSTOMER"));
    }
}
