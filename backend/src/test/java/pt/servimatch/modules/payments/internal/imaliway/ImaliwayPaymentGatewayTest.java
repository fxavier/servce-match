package pt.servimatch.modules.payments.internal.imaliway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.payments.Charge;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import javax.crypto.Cipher;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Base64;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Adaptador do iMaliWay contra um servidor HTTP local (nunca a Paytek). As respostas
 * 200 usam as fixtures "documentadas, não capturadas" de {@code src/test/resources/imaliway}
 * (ADR-0016, exceção do ADR-0018): provam a nossa leitura da documentação, não o
 * fornecedor — não autorizam produção. O que a documentação não diz tem teste
 * {@code TODO_PAYTEK_*}.
 */
class ImaliwayPaymentGatewayTest {

    private static final Instant NOW = Instant.parse("2026-12-19T10:00:00Z");
    private static final ChargeRef REF = new ChargeRef("AB12CD34EF56");
    private static final Msisdn PAYER = Msisdn.parse("+258840000012");
    private static final String API_CREDENTIAL = "placeholder-credential-for-tests";
    private static final String STORE = "123456789";

    private static final KeyPair KEYS = newKeyPair();

    private HttpServer server;
    private final List<Seen> seen = new CopyOnWriteArrayList<>();
    private volatile int postStatus = 200;
    private volatile String postBody = "";
    private volatile int getStatus = 200;
    private volatile String getBody = "";
    private volatile long delayMillis = 0;

    private record Seen(String method, String path, String query, com.sun.net.httpserver.Headers headers, String body) {
    }

    @BeforeEach
    void startStub() throws IOException {
        server = HttpServer.create(new InetSocketAddress("localhost", 0), 0);
        server.createContext("/", exchange -> {
            String body = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
            seen.add(new Seen(exchange.getRequestMethod(), exchange.getRequestURI().getPath(),
                    exchange.getRequestURI().getRawQuery(), exchange.getRequestHeaders(), body));
            if (delayMillis > 0) {
                try {
                    Thread.sleep(delayMillis);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                }
            }
            boolean post = "POST".equals(exchange.getRequestMethod());
            byte[] payload = (post ? postBody : getBody).getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(post ? postStatus : getStatus, payload.length == 0 ? -1 : payload.length);
            if (payload.length > 0) {
                exchange.getResponseBody().write(payload);
            }
            exchange.close();
        });
        server.start();
    }

    @AfterEach
    void stopStub() {
        server.stop(0);
    }

    private String baseUrl() {
        return "http://localhost:" + server.getAddress().getPort() + "/api/v2/";
    }

    private ImaliwayPaymentGateway gateway() {
        return gateway(Duration.ofSeconds(5));
    }

    private ImaliwayPaymentGateway gateway(Duration timeout) {
        return new ImaliwayPaymentGateway(new ImaliwayProperties(baseUrl(), "client-1", API_CREDENTIAL, pem(),
                STORE, "unused-here", Duration.ofMinutes(5), timeout), new ObjectMapper(), Clock.fixed(NOW, ZoneOffset.UTC));
    }

    private static Charge charge(long cents, MobileWallet wallet) {
        return new Charge(REF, cents, "MZN", PAYER, wallet, NOW.plus(Duration.ofMinutes(15)));
    }

    private JsonNode lastPostBody() throws IOException {
        Seen post = seen.stream().filter(s -> "POST".equals(s.method())).reduce((a, b) -> b).orElseThrow();
        return new ObjectMapper().readTree(post.body());
    }

    // --- pedido de cobrança ---

    @Test
    void sendsTheDocumentedPushRequestBody() throws Exception {
        postBody = ImaliwayFixtures.read("push-response-pending.json");

        ChargeStatus status = gateway().requestCharge(charge(120000, MobileWallet.MPESA));

        assertThat(status).isEqualTo(new ChargeStatus.Pending());
        Seen request = seen.getFirst();
        assertThat(request.method()).isEqualTo("POST");
        assertThat(request.path()).isEqualTo("/api/v2/payments");
        assertThat(request.headers().getFirst("Authorization")).startsWith("Bearer ");
        assertThat(request.headers().getFirst("X-Client-ID")).isEqualTo("client-1");
        assertThat(request.headers().getFirst("Accept")).contains("application/json");
        assertThat(request.headers().getFirst("Content-Type")).contains("application/json");
        JsonNode body = lastPostBody();
        assertThat(body.get("client_account_number").asText()).isEqualTo("840000012");
        assertThat(body.get("amount").asText()).isEqualTo("1200.00");
        assertThat(body.get("store_account_number").asText()).isEqualTo(STORE);
        assertThat(body.get("partner_transaction_id").asText()).isEqualTo("AB12CD34EF56");
        assertThat(body.get("payment_method").asText()).isEqualTo("mpesa");
        assertThat(body.get("payment_type").asText()).isEqualTo("push");
        assertThat(body.get("transaction_type").asText()).isEqualTo("C2B");
        assertThat(body.has("currency")).as("a API não tem campo de moeda (MZN implícito)").isFalse();
        assertThat(body.size()).isEqualTo(8);
    }

    @Test
    void TODO_PAYTEK_expirationDatetimeIsMaputoLocalTime() throws Exception {
        postBody = ImaliwayFixtures.read("push-response-pending.json");

        gateway().requestCharge(charge(120000, MobileWallet.MPESA));

        // 10:00Z + 15 min = 10:15Z = 12:15 em Maputo (UTC+2). O fuso da cadeia não é documentado.
        assertThat(lastPostBody().get("expiration_datetime").asText()).isEqualTo("2026-12-19 12:15:00");
    }

    @ParameterizedTest
    @CsvSource({"MPESA,mpesa", "EMOLA,emola", "MKESH,mkesh"})
    void sendsTheLowercaseWalletMethodAndNeverImali(MobileWallet wallet, String method) throws Exception {
        postBody = ImaliwayFixtures.read("push-response-pending.json");

        gateway().requestCharge(charge(120000, wallet));

        assertThat(lastPostBody().get("payment_method").asText()).isEqualTo(method).isNotEqualTo("imali");
        assertThat(MobileWallet.values()).extracting(Enum::name).doesNotContain("IMALI");
    }

    @ParameterizedTest
    @CsvSource({"PENDING", "SUCCESS", "FAILED", "EXPIRED"})
    void mapsTheDocumentedStatusOfAnAcceptedRequest(String gatewayStatus) {
        postBody = "{\"data\":{\"status\":\"" + gatewayStatus + "\"}}";

        ChargeStatus status = gateway().requestCharge(charge(120000, MobileWallet.MPESA));

        assertThat(status).isEqualTo(switch (gatewayStatus) {
            case "PENDING" -> new ChargeStatus.Pending();
            case "SUCCESS" -> new ChargeStatus.Succeeded(NOW);
            case "FAILED" -> new ChargeStatus.Failed("REJECTED");
            default -> new ChargeStatus.Expired();
        });
    }

    @ParameterizedTest
    @CsvSource({"401,REJECTED", "402,INVALID_AMOUNT", "404,ACCOUNT_INVALID", "407,INSUFFICIENT_BALANCE",
            "408,BLOCKED", "409,AMOUNT_UNAVAILABLE", "501,LIMIT_REACHED", "502,LIMIT_REACHED"})
    void mapsTheDocumentedPayerSideErrorsToFailureReasons(int httpStatus, String reason) {
        postStatus = httpStatus;
        postBody = "{\"error\":\"detail that must never be logged\"}";

        assertThat(gateway().requestCharge(charge(120000, MobileWallet.MPESA))).isEqualTo(new ChargeStatus.Failed(reason));
    }

    @ParameterizedTest
    @ValueSource(ints = {400, 405, 422, 500, 503})
    void requestAndConfigurationErrorsAreUnreachableNeverAFailure(int httpStatus) {
        postStatus = httpStatus;
        postBody = "{}";

        assertThat(gateway().requestCharge(charge(120000, MobileWallet.MPESA))).isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void aRepeatedReferenceResolvesThroughStatusWithTheSameReferenceAndNeverANewOne() {
        postStatus = 406;
        postBody = "{}";
        getBody = ImaliwayFixtures.read("status-pending.json");

        ChargeStatus status = gateway().requestCharge(charge(120000, MobileWallet.MPESA));

        assertThat(status).isEqualTo(new ChargeStatus.Pending());
        assertThat(seen).extracting(Seen::method).containsExactly("POST", "GET");
        assertThat(seen.get(1).query()).contains("partner_transaction_id=AB12CD34EF56").contains("payment_type=push");
    }

    @Test
    void aTimeoutIsUnreachable() {
        delayMillis = 1500;
        postBody = ImaliwayFixtures.read("push-response-pending.json");

        assertThat(gateway(Duration.ofMillis(300)).requestCharge(charge(120000, MobileWallet.MPESA)))
                .isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void anUnreachableHostIsUnreachable() {
        server.stop(0);

        assertThat(gateway(Duration.ofMillis(500)).requestCharge(charge(120000, MobileWallet.MPESA)))
                .isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void anUnreadableSuccessBodyIsUnreachableBecauseThePushMayHaveBeenSent() {
        postBody = "<html>not json</html>";

        assertThat(gateway().requestCharge(charge(120000, MobileWallet.MPESA))).isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void withoutConfigurationItFailsClosedWithoutAnyHttpCall() {
        ImaliwayPaymentGateway unconfigured = new ImaliwayPaymentGateway(
                new ImaliwayProperties(baseUrl(), "", "", "", "", "", null, null), new ObjectMapper(), Clock.fixed(NOW, ZoneOffset.UTC));

        assertThat(unconfigured.requestCharge(charge(120000, MobileWallet.MPESA))).isEqualTo(new ChargeStatus.Unreachable("not configured"));
        assertThat(unconfigured.status(REF)).isEqualTo(new ChargeStatus.Unreachable("not configured"));
        assertThat(seen).isEmpty();
    }

    @Test
    void anAmountBelowTheDocumentedMinimumOrAForeignCurrencyIsNeverSent() {
        assertThat(gateway().requestCharge(charge(999, MobileWallet.MPESA))).isEqualTo(new ChargeStatus.Failed("INVALID_AMOUNT"));
        assertThat(gateway().requestCharge(new Charge(REF, 120000, "EUR", PAYER, MobileWallet.MPESA, NOW.plusSeconds(900))))
                .isEqualTo(new ChargeStatus.Failed("UNSUPPORTED_CURRENCY"));
        assertThat(seen).isEmpty();
    }

    @Test
    void TODO_PAYTEK_bearerIsBase64RsaPkcs1OfApiKey() throws Exception {
        postBody = ImaliwayFixtures.read("push-response-pending.json");

        gateway().requestCharge(charge(120000, MobileWallet.MPESA));

        String bearer = seen.getFirst().headers().getFirst("Authorization").substring("Bearer ".length());
        Cipher cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding");
        cipher.init(Cipher.DECRYPT_MODE, KEYS.getPrivate());
        String decrypted = new String(cipher.doFinal(Base64.getDecoder().decode(bearer)), StandardCharsets.UTF_8);
        assertThat(decrypted).isEqualTo(API_CREDENTIAL);
    }

    @Test
    void anUnusablePublicKeyDisablesChargesInsteadOfThrowing() {
        ImaliwayPaymentGateway broken = new ImaliwayPaymentGateway(new ImaliwayProperties(baseUrl(), "client-1", API_CREDENTIAL,
                "not a pem", STORE, "unused-here", null, null), new ObjectMapper(), Clock.fixed(NOW, ZoneOffset.UTC));

        assertThat(broken.requestCharge(charge(120000, MobileWallet.MPESA))).isEqualTo(new ChargeStatus.Unreachable("not configured"));
    }

    @Test
    void neitherTheChargeNorThePropertiesRevealThePayerNumberOrTheCredentials() {
        String rendered = charge(120000, MobileWallet.MPESA).toString()
                + new ImaliwayProperties(baseUrl(), "client-1", API_CREDENTIAL, pem(), STORE, "unused-here", null, null);

        assertThat(rendered).doesNotContain("840000012").doesNotContain("+258840000012")
                .doesNotContain(API_CREDENTIAL).doesNotContain("unused-here").doesNotContain("BEGIN PUBLIC KEY");
        assertThat(rendered).contains("+258 84 ••• ••12");
    }

    // --- consulta de estado ---

    @Test
    void statusReadsThePendingFixtureAndAsksByPartnerTransactionId() {
        getBody = ImaliwayFixtures.read("status-pending.json");

        assertThat(gateway().status(REF)).isEqualTo(new ChargeStatus.Pending());
        Seen request = seen.getFirst();
        assertThat(request.method()).isEqualTo("GET");
        assertThat(request.path()).isEqualTo("/api/v2/payments/status");
        assertThat(request.query()).isEqualTo("payment_type=push&partner_transaction_id=AB12CD34EF56");
    }

    @ParameterizedTest
    @CsvSource({"SUCCESS", "FAILED", "EXPIRED"})
    void statusMapsTheOtherDocumentedStates(String gatewayStatus) {
        getBody = "{\"data\":{\"status\":\"" + gatewayStatus + "\"}}";

        assertThat(gateway().status(REF)).isEqualTo(switch (gatewayStatus) {
            case "SUCCESS" -> new ChargeStatus.Succeeded(NOW);
            case "FAILED" -> new ChargeStatus.Failed("REJECTED");
            default -> new ChargeStatus.Expired();
        });
    }

    @Test
    void TODO_PAYTEK_statusNotFoundMapsToNotFound() {
        getStatus = 404;
        getBody = "{}";

        assertThat(gateway().status(REF)).isEqualTo(new ChargeStatus.NotFound());
    }

    @Test
    void statusWithAnUnexpectedCodeIsUnreachable() {
        getStatus = 500;
        getBody = "{}";

        assertThat(gateway().status(REF)).isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void chargeRefRejectsAnythingThatIsNotTwelveUppercaseAlphanumerics() {
        AtomicInteger rejected = new AtomicInteger();
        for (String bad : new String[] {"short", "lowercase123", "ABCDEFGHIJKLM", "AB12CD34EF5!", ""}) {
            try {
                new ChargeRef(bad);
            } catch (IllegalArgumentException e) {
                rejected.incrementAndGet();
            }
        }
        assertThat(rejected.get()).isEqualTo(5);
        assertThat(ChargeRef.random(new java.security.SecureRandom()).value()).matches("^[A-Z0-9]{12}$");
    }

    private static KeyPair newKeyPair() {
        try {
            KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
            generator.initialize(2048);
            return generator.generateKeyPair();
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    static String pem() {
        return "-----BEGIN PUBLIC KEY-----\n"
                + Base64.getMimeEncoder(64, "\n".getBytes(StandardCharsets.UTF_8)).encodeToString(KEYS.getPublic().getEncoded())
                + "\n-----END PUBLIC KEY-----";
    }
}
