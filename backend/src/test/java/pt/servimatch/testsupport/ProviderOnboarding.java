package pt.servimatch.testsupport;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Onboarding de prestador e pedidos pelos caminhos HTTP de produção (JIT,
 * {@code PUT /v1/providers/me}, aprovação por ADMIN, criação/publicação de
 * pedido), sem {@code INSERT} nas tabelas dos módulos. Usado pelos testes
 * transversais com tokens sintéticos.
 */
public final class ProviderOnboarding {

    private final MockMvc mockMvc;
    private final ObjectMapper objectMapper;

    public ProviderOnboarding(MockMvc mockMvc, ObjectMapper objectMapper) {
        this.mockMvc = mockMvc;
        this.objectMapper = objectMapper;
    }

    public static RequestPostProcessor providerJwt(String subject) {
        return jwt().jwt(b -> b.subject(subject)).authorities(new SimpleGrantedAuthority("ROLE_PROVIDER"));
    }

    public static RequestPostProcessor customerJwt(String subject) {
        return jwt().jwt(b -> b.subject(subject)).authorities(new SimpleGrantedAuthority("ROLE_CUSTOMER"));
    }

    public static RequestPostProcessor adminJwt(String subject) {
        return jwt().jwt(b -> b.subject(subject)).authorities(new SimpleGrantedAuthority("ROLE_ADMIN"));
    }

    /** Provisiona o prestador (primeiro GET), fixa categoria e distritos e aprova-o por ADMIN. Devolve o {@code provider_profile.id}. */
    public UUID approvedProvider(String providerSub, UUID categoryId, String... regionCodes) throws Exception {
        String body = mockMvc.perform(get("/v1/providers/me").with(providerJwt(providerSub)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        UUID providerId = UUID.fromString(objectMapper.readTree(body).get("id").asText());
        putProfile(providerSub, categoryId, regionCodes).andExpect(status().isOk());
        mockMvc.perform(patch("/v1/admin/providers/{id}/approval", providerId)
                        .with(adminJwt("kc-onboarding-admin-" + UUID.randomUUID()))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"decision\":\"APPROVED\"}"))
                .andExpect(status().isOk());
        return providerId;
    }

    /** {@code PUT /v1/providers/me} com a categoria e os distritos dados. */
    public ResultActions putProfile(String providerSub, UUID categoryId, String... regionCodes) throws Exception {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("headline", "Canalizador certificado");
        body.put("bio", "Prestador de teste.");
        body.put("categoryIds", List.of(categoryId.toString()));
        body.put("regionCodes", List.of(regionCodes));
        body.put("portfolioImageIds", List.of());
        return mockMvc.perform(put("/v1/providers/me")
                .with(providerJwt(providerSub))
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(body)));
    }

    /** Cliente cria e publica um pedido no distrito dado (sem coordenadas: casa só por região administrativa). */
    public UUID publishedRequest(String customerSub, UUID categoryId, String regionCode, String provinceCode) throws Exception {
        Map<String, Object> address = new LinkedHashMap<>();
        address.put("line1", "Rua Teste 123");
        address.put("city", "Maputo");
        address.put("regionCode", regionCode);
        address.put("provinceCode", provinceCode);
        address.put("country", "MZ");
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("categoryId", categoryId.toString());
        body.put("title", "Fuga de água na cozinha");
        body.put("description", "Torneira a pingar sem parar desde ontem.");
        body.put("address", address);
        body.put("urgency", "NORMAL");
        String created = mockMvc.perform(post("/v1/requests")
                        .with(customerJwt(customerSub))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(body)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        UUID requestId = UUID.fromString(objectMapper.readTree(created).get("id").asText());
        mockMvc.perform(post("/v1/requests/{id}/publish", requestId).with(customerJwt(customerSub)))
                .andExpect(status().isOk());
        return requestId;
    }
}
