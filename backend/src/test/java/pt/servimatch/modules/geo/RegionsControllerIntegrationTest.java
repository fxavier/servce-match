package pt.servimatch.modules.geo;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import pt.servimatch.testsupport.OpenApiSpec;
import pt.servimatch.testsupport.SharedPostgis;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** {@code GET /v1/regions}: público, forma do contrato 2.0.0 e cache de 1 dia. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("requests-it")
class RegionsControllerIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void anonymousGetReturnsElevenProvincesWithDistrictsAndPublicCache() throws Exception {
        mockMvc.perform(get("/v1/regions"))
                .andExpect(status().isOk())
                .andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("max-age=86400")))
                .andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("public")))
                .andExpect(jsonPath("$.length()").value(11))
                .andExpect(jsonPath("$[0].code").value(org.hamcrest.Matchers.matchesPattern("^MZ-[A-Z]{1,3}$")))
                .andExpect(jsonPath("$[0].districts").isNotEmpty());
    }

    @Test
    void bodyValidatesAgainstTheContractProvinceSchema() throws Exception {
        String body = mockMvc.perform(get("/v1/regions")).andReturn().getResponse().getContentAsString();
        JsonNode json = objectMapper.readTree(body);

        OpenApiSpec.load().assertEachItemMatchesSchema(json, "Province");
        assertThat(json.get(0).get("districts").get(0).has("provinceCode")).isFalse();
    }
}
