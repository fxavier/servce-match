package pt.servimatch.modules.payments;

import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.read.ListAppender;
import com.jayway.jsonpath.JsonPath;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;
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
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayFixtures;
import pt.servimatch.testsupport.SharedPostgis;
import pt.servimatch.testsupport.TestDatabase;

import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.time.Instant;
import java.util.Base64;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Endpoints do contrato de subscrição e o webhook, ponta a ponta contra Postgres real
 * e o adaptador iMaliWay <b>real</b> apontado a um servidor HTTP local (nunca a Paytek).
 * A ativação só acontece por webhook assinado: é o único caminho usado para chegar a
 * {@code ACTIVE} aqui.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles({"payments-it", "test"})
class PaymentsApiIntegrationTest {

    private static final String HMAC_KEY = "placeholder-hmac-key-for-api-tests";
    private static final String MSISDN = "+258840000012";
    /** Dígitos nacionais, sem fronteira de palavra: tem de não aparecer em respostas nem em logs. */
    private static final Pattern NATIONAL_NUMBER = Pattern.compile("(?<![0-9A-Za-z-])8[2-7][0-9]{7}(?![0-9A-Za-z-])");

    private static HttpServer gatewayStub;
    private static String gatewayBaseUrl;
    private static final List<String> chargeBodies = new CopyOnWriteArrayList<>();
    private static volatile int chargeStatusCode = 200;

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcClient jdbcClient;

    private ListAppender<ILoggingEvent> logs;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) throws Exception {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
        startStub();
        KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(2048);
        KeyPair keys = generator.generateKeyPair();
        String pem = "-----BEGIN PUBLIC KEY-----\n" + Base64.getEncoder().encodeToString(keys.getPublic().getEncoded())
                + "\n-----END PUBLIC KEY-----";
        registry.add("IMALIWAY_BASE_URL", () -> gatewayBaseUrl);
        registry.add("IMALIWAY_CLIENT_ID", () -> "client-test");
        registry.add("IMALIWAY_API_KEY", () -> "placeholder-credential-for-tests");
        registry.add("IMALIWAY_PUBLIC_KEY", () -> pem);
        registry.add("IMALIWAY_STORE_ACCOUNT", () -> "123456789");
        registry.add("IMALIWAY_WEBHOOK_SECRET", () -> HMAC_KEY);
    }

    private static synchronized void startStub() throws Exception {
        if (gatewayStub != null) {
            return;
        }
        gatewayStub = HttpServer.create(new InetSocketAddress("localhost", 0), 0);
        gatewayStub.createContext("/", exchange -> {
            String request = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
            boolean post = "POST".equals(exchange.getRequestMethod());
            if (post) {
                chargeBodies.add(request);
            }
            int code = post ? chargeStatusCode : 200;
            byte[] body = (code == 200 ? "{\"data\":{\"status\":\"PENDING\"}}" : "{}").getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(code, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        gatewayStub.start();
        gatewayBaseUrl = "http://localhost:" + gatewayStub.getAddress().getPort() + "/api/v2";
    }

    @AfterAll
    static void stopStub() {
        if (gatewayStub != null) {
            gatewayStub.stop(0);
        }
    }

    @BeforeEach
    void captureLogs() {
        chargeStatusCode = 200;
        chargeBodies.clear();
        logs = new ListAppender<>();
        logs.start();
        ((Logger) LoggerFactory.getLogger(Logger.ROOT_LOGGER_NAME)).addAppender(logs);
    }

    @AfterEach
    void releaseLogs() {
        ((Logger) LoggerFactory.getLogger(Logger.ROOT_LOGGER_NAME)).detachAppender(logs);
        jdbcClient.sql("UPDATE payment SET status = 'FAILED' WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')").update();
    }

    private static RequestPostProcessor provider(String sub) {
        return jwt().jwt(b -> b.subject(sub)).authorities(new SimpleGrantedAuthority("ROLE_PROVIDER"));
    }

    private String registerProvider() {
        String sub = "kc-api-" + UUID.randomUUID();
        UUID userId = UUID.randomUUID();
        jdbcClient.sql("INSERT INTO users (id, keycloak_sub, email, display_name) VALUES (:id, :sub, :email, 'API Test')")
                .param("id", userId).param("sub", sub).param("email", sub + "@example.test").update();
        jdbcClient.sql("INSERT INTO provider_profile (id, user_id) VALUES (:id, :userId)")
                .param("id", UUID.randomUUID()).param("userId", userId).update();
        return sub;
    }

    private String checkoutBody(UUID planId, String msisdn, String wallet) {
        return "{\"planId\":\"" + planId + "\",\"payerMsisdn\":\"" + msisdn + "\",\"wallet\":\"" + wallet + "\"}";
    }

    private String checkout(String sub, UUID planId) throws Exception {
        return mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
    }

    private String lastChargeRef() {
        return JsonPath.read(chargeBodies.getLast(), "$.partner_transaction_id");
    }

    private void signedWebhook(String eventId, String type, String ref) throws Exception {
        String body = "{\"id\":\"" + eventId + "\",\"type\":\"" + type + "\",\"data\":{\"partner_transaction_id\":\"" + ref + "\"}}";
        long ts = Instant.now().getEpochSecond();
        mockMvc.perform(post("/v1/webhooks/payments/imaliway")
                        .header("X-Webhook-Id", eventId).header("X-Webhook-Timestamp", Long.toString(ts))
                        .header("X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, Long.toString(ts), body))
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isNoContent());
    }

    private String subscriptionStatus(String sub) throws Exception {
        return JsonPath.read(mockMvc.perform(get("/v1/subscriptions/me").with(provider(sub)))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString(), "$.status");
    }

    private UUID activeSubscriber(String sub, UUID planId) throws Exception {
        checkout(sub, planId);
        signedWebhook("evt-" + UUID.randomUUID(), "payment.success", lastChargeRef());
        return UUID.fromString(JsonPath.read(mockMvc.perform(get("/v1/subscriptions/me").with(provider(sub)))
                .andReturn().getResponse().getContentAsString(), "$.id"));
    }

    // --- auth ---

    @Test
    void listSubscriptionPlansIsPublic() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 9900);

        mockMvc.perform(get("/v1/subscription-plans"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.id=='" + planId + "')].price.amountCents").value(9900));
    }

    @Test
    void everySubscriptionEndpointRequiresAuthenticationAndTheProviderRole() throws Exception {
        String body = checkoutBody(UUID.randomUUID(), MSISDN, "MPESA");
        String payer = "{\"payerMsisdn\":\"" + MSISDN + "\",\"wallet\":\"MPESA\"}";
        RequestPostProcessor customer = jwt().authorities(new SimpleGrantedAuthority("ROLE_CUSTOMER"));

        mockMvc.perform(post("/v1/subscriptions").contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/v1/subscriptions/me")).andExpect(status().isUnauthorized());
        mockMvc.perform(post("/v1/subscriptions").with(customer).contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isForbidden());
        mockMvc.perform(get("/v1/subscriptions/me").with(customer)).andExpect(status().isForbidden());
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(customer)).andExpect(status().isForbidden());
        mockMvc.perform(put("/v1/subscriptions/me/payer").with(customer).contentType(MediaType.APPLICATION_JSON).content(payer)).andExpect(status().isForbidden());
        mockMvc.perform(post("/v1/subscriptions/me/non-renewal").with(customer)).andExpect(status().isForbidden());
        mockMvc.perform(delete("/v1/subscriptions/me/non-renewal").with(customer)).andExpect(status().isForbidden());
    }

    // --- checkout ---

    @Test
    void checkoutSendsAPushAndNeverActivatesNorLeaksTheNumber() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();

        String response = mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("PENDING"))
                .andExpect(jsonPath("$.wallet").value("MPESA"))
                .andExpect(jsonPath("$.maskedMsisdn").value("+258 84 ••• ••12"))
                .andExpect(jsonPath("$.chargeStatus").value("PUSH_SENT"))
                .andReturn().getResponse().getContentAsString();

        assertThat(NATIONAL_NUMBER.matcher(response).find()).isFalse();
        assertThat(chargeBodies).hasSize(1);
        assertThat((String) JsonPath.read(chargeBodies.getFirst(), "$.client_account_number")).isEqualTo("840000012");
        assertThat((String) JsonPath.read(chargeBodies.getFirst(), "$.amount")).isEqualTo("45.00");
        assertThat(subscriptionStatus(sub)).isEqualTo("PENDING");
    }

    @Test
    void anInvalidNumberOrWalletIsA400WithoutEchoingIt() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();

        for (String[] bad : new String[][] {{"+258810000000", "MPESA"}, {MSISDN, "IMALI"}, {"840000012", "MPESA"}}) {
            String body = mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                            .content(checkoutBody(planId, bad[0], bad[1])))
                    .andExpect(status().isBadRequest())
                    .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                    .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/validation"))
                    .andReturn().getResponse().getContentAsString();
            assertThat(body).doesNotContain("810000000").doesNotContain("840000012");
        }
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"planId\":\"" + planId + "\"}"))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/v1/subscriptions/me").with(provider(sub))).andExpect(status().isNotFound());
        assertThat(chargeBodies).isEmpty();
    }

    @Test
    void anUnknownOrInactivePlanIs422() throws Exception {
        UUID inactive = TestDatabase.createPlan(jdbcClient, 4500);
        jdbcClient.sql("UPDATE subscription_plan SET active = false WHERE id = :id").param("id", inactive).update();
        String sub = registerProvider();

        for (UUID plan : new UUID[] {UUID.randomUUID(), inactive}) {
            mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                            .content(checkoutBody(plan, MSISDN, "MPESA")))
                    .andExpect(status().isUnprocessableEntity());
        }
    }

    @Test
    void repeatedCheckoutReusesTheSubscriptionAndTheLivePush() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();

        String first = checkout(sub, planId);
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.subscriptionId").value((String) JsonPath.read(first, "$.subscriptionId")))
                .andExpect(jsonPath("$.chargeStatus").value("ALREADY_PENDING"));
        assertThat(chargeBodies).hasSize(1);
    }

    @Test
    void aRejectedPushIsReportedAndTheSubscriptionStaysPending() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        chargeStatusCode = 407;

        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("PENDING"))
                .andExpect(jsonPath("$.chargeStatus").value("PAYER_REJECTED"));
        assertThat(subscriptionStatus(sub)).isEqualTo("PENDING");

        // M1: pausa de 10 min depois de uma recusa; o contrato não documenta 429, responde-se 409 com Retry-After.
        chargeStatusCode = 200;
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub)))
                .andExpect(status().isConflict())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.header().exists("Retry-After"));
        // Passado o tempo (recua-se o relógio das linhas, não há relógio injetável no contentor Spring):
        jdbcClient.sql("UPDATE payment SET created_at = created_at - interval '11 minutes' WHERE subscription_id IN "
                + "(SELECT s.id FROM subscription s JOIN provider_profile pp ON pp.id = s.provider_id JOIN users u ON u.id = pp.user_id "
                + "WHERE u.keycloak_sub = :sub)").param("sub", sub).update();
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub)))
                .andExpect(status().isAccepted())
                .andExpect(jsonPath("$.chargeStatus").value("PUSH_SENT"))
                .andExpect(jsonPath("$.maskedMsisdn").value("+258 84 ••• ••12"))
                .andExpect(jsonPath("$.wallet").value("MPESA"));
    }

    // --- ativação só por webhook verificado ---

    @Test
    void onlyAVerifiedWebhookActivatesAndTheMeEndpointMirrorsIt() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        checkout(sub, planId);
        String ref = lastChargeRef();
        String body = "{\"id\":\"x\",\"type\":\"payment.success\",\"data\":{\"partner_transaction_id\":\"" + ref + "\"}}";

        mockMvc.perform(post("/v1/webhooks/payments/imaliway").header("X-Webhook-Id", "evt-" + UUID.randomUUID())
                        .header("X-Webhook-Timestamp", Long.toString(Instant.now().getEpochSecond()))
                        .header("X-Webhook-Signature", "sha256=deadbeef")
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/unauthenticated"));
        assertThat(subscriptionStatus(sub)).isEqualTo("PENDING");

        signedWebhook("evt-" + UUID.randomUUID(), "payment.success", ref);

        mockMvc.perform(get("/v1/subscriptions/me").with(provider(sub)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ACTIVE"))
                .andExpect(jsonPath("$.currentPeriodEnd").exists())
                .andExpect(jsonPath("$.agreedPrice.amountCents").value(4500))
                .andExpect(jsonPath("$.agreedPrice.currency").value("MZN"))
                .andExpect(jsonPath("$.payer.maskedMsisdn").value("+258 84 ••• ••12"))
                .andExpect(jsonPath("$.payer.wallet").value("MPESA"));
    }

    @Test
    void aSecondCheckoutOnAnActiveSubscriptionIs422AndPayNowIs409() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        activeSubscriber(sub, planId);

        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isUnprocessableEntity());
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub)))
                .andExpect(status().isConflict())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
    }

    @Test
    void payNowWithoutAnySubscriptionIs404() throws Exception {
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(registerProvider())))
                .andExpect(status().isNotFound());
    }

    // --- pagador e não-renovação ---

    @Test
    void changingThePayerReturnsTheMaskedNewOneAndRejectsInvalidInput() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        checkout(sub, planId);
        // Com o push vivo o pagador não muda (H1); expirado o push, muda.
        jdbcClient.sql("UPDATE payment SET status = 'EXPIRED' WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')").update();

        String response = mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"payerMsisdn\":\"+258860000099\",\"wallet\":\"EMOLA\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.payer.maskedMsisdn").value("+258 86 ••• ••99"))
                .andExpect(jsonPath("$.payer.wallet").value("EMOLA"))
                .andReturn().getResponse().getContentAsString();
        assertThat(NATIONAL_NUMBER.matcher(response).find()).isFalse();

        String bad = mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"payerMsisdn\":\"+258810000001\",\"wallet\":\"EMOLA\"}"))
                .andExpect(status().isBadRequest()).andReturn().getResponse().getContentAsString();
        assertThat(bad).doesNotContain("810000001");
        mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(registerProvider())).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"payerMsisdn\":\"+258860000099\",\"wallet\":\"EMOLA\"}"))
                .andExpect(status().isNotFound());
    }

    @Test
    void changingThePayerOfATerminalSubscriptionIs409() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        UUID providerId = jdbcClient.sql("SELECT pp.id FROM provider_profile pp JOIN users u ON u.id = pp.user_id WHERE u.keycloak_sub = :s")
                .param("s", sub).query(UUID.class).single();
        // CANCELLED por INSERT: a transição que o produz (graça esgotada / não-renovação) é testada em
        // SubscriptionRenewalCycleTest (exhaustedGraceCancels..., declaredNonRenewalSuppresses...).
        jdbcClient.sql("""
                        INSERT INTO subscription (id, provider_id, plan_id, status, agreed_amount_cents, agreed_currency, payer_msisdn, payer_wallet)
                        VALUES (:id, :p, :plan, 'CANCELLED', 4500, 'MZN', :msisdn, 'MPESA')
                        """)
                .param("id", UUID.randomUUID()).param("p", providerId).param("plan", planId).param("msisdn", MSISDN).update();

        mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"payerMsisdn\":\"+258860000099\",\"wallet\":\"EMOLA\"}"))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/v1/subscriptions/me/non-renewal").with(provider(sub))).andExpect(status().isConflict());
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub))).andExpect(status().isConflict());
    }

    @Test
    void nonRenewalCanBeDeclaredAndWithdrawnOnAnActiveSubscriptionButNotOnAPendingOne() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String pending = registerProvider();
        checkout(pending, planId);
        mockMvc.perform(post("/v1/subscriptions/me/non-renewal").with(provider(pending))).andExpect(status().isConflict());

        String sub = registerProvider();
        activeSubscriber(sub, planId);
        mockMvc.perform(post("/v1/subscriptions/me/non-renewal").with(provider(sub)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.cancelAtPeriodEnd").value(true));
        mockMvc.perform(delete("/v1/subscriptions/me/non-renewal").with(provider(sub)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.cancelAtPeriodEnd").value(false));
        mockMvc.perform(post("/v1/subscriptions/me/non-renewal").with(provider(registerProvider()))).andExpect(status().isNotFound());
    }

    // --- GET /me ---

    @Test
    void getMySubscriptionIs404ForNoProfileAndForNeverSubscribed() throws Exception {
        mockMvc.perform(get("/v1/subscriptions/me").with(provider("kc-none-" + UUID.randomUUID())))
                .andExpect(status().isNotFound())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/not-found"));
        mockMvc.perform(get("/v1/subscriptions/me").with(provider(registerProvider()))).andExpect(status().isNotFound());
    }

    // --- webhook ---

    @Test
    void webhookDuplicateDeliveryIsANoOpOnTheSecondCall() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        checkout(sub, planId);
        String eventId = "evt-dup-" + UUID.randomUUID();

        signedWebhook(eventId, "payment.pending", lastChargeRef());
        signedWebhook(eventId, "payment.pending", lastChargeRef());

        assertThat(jdbcClient.sql("SELECT count(*) FROM payment_gateway_event WHERE gateway = 'imaliway' AND raw_event_id = :id")
                .param("id", eventId).query(Long.class).single()).isEqualTo(1L);
    }

    @Test
    void webhookMalformedUnknownGatewayAndOversizedBodiesAreClientErrorsNotServerErrors() throws Exception {
        String malformed = "not json at all {{{";
        long ts = Instant.now().getEpochSecond();
        mockMvc.perform(post("/v1/webhooks/payments/imaliway").header("X-Webhook-Id", "evt-" + UUID.randomUUID())
                        .header("X-Webhook-Timestamp", Long.toString(ts))
                        .header("X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, Long.toString(ts), malformed))
                        .contentType(MediaType.APPLICATION_JSON).content(malformed))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/v1/webhooks/payments/stripe").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/v1/webhooks/payments/imaliway").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pad\":\"" + "x".repeat(300_000) + "\"}"))
                .andExpect(status().isBadRequest());
    }

    // --- PII em logs (AC7) ---

    @Test
    void noLogLineEverContainsAPayerNumber() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        chargeStatusCode = 407;
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                .content(checkoutBody(planId, MSISDN, "MPESA")));
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                .content(checkoutBody(planId, "+258810000000", "MPESA")));
        chargeStatusCode = 200;
        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub)));
        signedWebhook("evt-" + UUID.randomUUID(), "payment.success", lastChargeRef());
        mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                .content("{\"payerMsisdn\":\"+258860000099\",\"wallet\":\"EMOLA\"}"));

        List<String> lines = logs.list.stream().map(ILoggingEvent::getFormattedMessage).toList();
        assertThat(lines).isNotEmpty();
        assertThat(lines).noneMatch(line -> NATIONAL_NUMBER.matcher(line).find());
        assertThat(lines).noneMatch(line -> line.contains("840000012") || line.contains("810000000") || line.contains("860000099"));
    }

    @Test
    void youCannotPayTheStarterPriceAndGetPremium() throws Exception {
        UUID starter = TestDatabase.createPlan(jdbcClient, 4500);
        UUID premium = TestDatabase.createPlan(jdbcClient, 9900);
        String sub = registerProvider();
        checkout(sub, starter);
        assertThat(chargeBodies).hasSize(1);

        // Com o push de 45,00 vivo, tentar reapontar para o plano de 99,00 (mesmo pagador) é recusado...
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(premium, MSISDN, "MPESA")))
                .andExpect(status().isConflict())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
        // ... e mudar o pagador por baixo do push também.
        mockMvc.perform(put("/v1/subscriptions/me/payer").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"payerMsisdn\":\"+258860000099\",\"wallet\":\"EMOLA\"}"))
                .andExpect(status().isConflict());

        mockMvc.perform(get("/v1/subscriptions/me").with(provider(sub)))
                .andExpect(jsonPath("$.agreedPrice.amountCents").value(4500))
                .andExpect(jsonPath("$.status").value("PENDING"));
        assertThat(chargeBodies).hasSize(1);
        // O mesmo plano e pagador continua idempotente.
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(starter, MSISDN, "MPESA")))
                .andExpect(status().isCreated()).andExpect(jsonPath("$.chargeStatus").value("ALREADY_PENDING"));
    }

    @Test
    void checkoutIsThrottledAfterThreePushesInAnHour() throws Exception {
        UUID planId = TestDatabase.createPlan(jdbcClient, 4500);
        String sub = registerProvider();
        checkout(sub, planId);
        for (int i = 0; i < 2; i++) {
            jdbcClient.sql("UPDATE payment SET status = 'EXPIRED' WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')").update();
            mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub))).andExpect(status().isAccepted());
        }
        jdbcClient.sql("UPDATE payment SET status = 'EXPIRED' WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')").update();
        int sent = chargeBodies.size();

        mockMvc.perform(post("/v1/subscriptions/me/payments").with(provider(sub)))
                .andExpect(status().isConflict())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.header().exists("Retry-After"));
        mockMvc.perform(post("/v1/subscriptions").with(provider(sub)).contentType(MediaType.APPLICATION_JSON)
                        .content(checkoutBody(planId, MSISDN, "MPESA")))
                .andExpect(status().isConflict())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.header().exists("Retry-After"));
        assertThat(chargeBodies).hasSize(sent);
    }
}
