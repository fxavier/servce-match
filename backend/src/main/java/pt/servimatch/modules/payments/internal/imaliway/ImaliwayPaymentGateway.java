package pt.servimatch.modules.payments.internal.imaliway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;
import pt.servimatch.modules.billing.BillingCalendar;
import pt.servimatch.modules.payments.Charge;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;
import pt.servimatch.modules.payments.PaymentGateway;

import javax.crypto.Cipher;
import java.io.IOException;
import java.math.BigDecimal;
import java.net.http.HttpClient;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.PublicKey;
import java.security.spec.X509EncodedKeySpec;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Adaptador do iMaliWay (Paytek), o único gateway (ADR-0018 D3): push USSD por
 * carteira móvel ({@code MPESA}, {@code EMOLA}, {@code MKESH} — nunca {@code imali},
 * ledger D22). O domínio não conhece nada disto; vê {@link ChargeStatus}.
 *
 * <p>Falha fechada: sem configuração completa {@code requestCharge} devolve
 * {@code Unreachable("not configured")} e {@code receive} rejeita — nunca lança no
 * arranque nem em runtime. Nunca regista o corpo de um pedido ou resposta, nem
 * credenciais, nem o número pagador.
 *
 * <p>Comportamentos não documentados (formato do <i>timestamp</i> do webhook,
 * codificação do {@code privateKey}, resposta a referência desconhecida, fuso de
 * {@code expiration_datetime}) seguem a decisão do ledger e têm testes
 * {@code TODO_PAYTEK_*}; as <i>fixtures</i> são "documentadas, não capturadas"
 * (ADR-0016, exceção do ADR-0018) e <b>não autorizam produção</b>.
 */
public class ImaliwayPaymentGateway implements PaymentGateway {

    private static final Logger log = LoggerFactory.getLogger(ImaliwayPaymentGateway.class);

    /** Mínimo documentado do {@code amount}: 10 MT. */
    private static final long MIN_AMOUNT_CENTS = 1000;
    private static final DateTimeFormatter EXPIRATION_FORMAT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private final ImaliwayProperties properties;
    private final ObjectMapper objectMapper;
    private final Clock clock;
    private final RestClient restClient;
    private final String bearer;
    private final ImaliwayWebhookVerifier webhookVerifier;

    public ImaliwayPaymentGateway(ImaliwayProperties properties, ObjectMapper objectMapper, Clock clock) {
        this.properties = properties;
        this.objectMapper = objectMapper;
        this.clock = clock;
        this.bearer = deriveBearer(properties.apiKey(), properties.publicKeyPem());
        this.restClient = buildRestClient(properties);
        this.webhookVerifier = new ImaliwayWebhookVerifier(
                properties.webhookSecret(), properties.webhookTolerance(), clock, objectMapper);
    }

    @Override
    public ChargeStatus requestCharge(Charge charge) {
        if (!configured()) {
            return new ChargeStatus.Unreachable("not configured");
        }
        if (!"MZN".equals(charge.currency())) {
            return new ChargeStatus.Failed("UNSUPPORTED_CURRENCY");
        }
        if (charge.amountCents() < MIN_AMOUNT_CENTS) {
            return new ChargeStatus.Failed("INVALID_AMOUNT");
        }
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("client_account_number", charge.payer().national());
        body.put("amount", BigDecimal.valueOf(charge.amountCents(), 2).toPlainString());
        body.put("store_account_number", properties.storeAccount());
        body.put("partner_transaction_id", charge.ref().value());
        body.put("payment_method", charge.wallet().name().toLowerCase(Locale.ROOT));
        body.put("payment_type", "push");
        body.put("transaction_type", "C2B");
        body.put("expiration_datetime", LocalDateTime.ofInstant(charge.expiresAt(), BillingCalendar.ZONE).format(EXPIRATION_FORMAT));
        Raw response;
        try {
            response = restClient.post().uri("/payments")
                    .headers(this::authenticate)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(body)
                    .exchange((request, reply) -> new Raw(reply.getStatusCode().value(), read(reply.getBody())));
        } catch (RuntimeException ioProblem) {
            log.error("iMaliWay charge request failed before a response (error={})", ioProblem.getClass().getSimpleName());
            return new ChargeStatus.Unreachable("transport");
        }
        return mapChargeResponse(charge.ref(), response);
    }

    private ChargeStatus mapChargeResponse(ChargeRef ref, Raw response) {
        return switch (response.status()) {
            case 200, 201 -> fromBody(response.body());
            case 401 -> new ChargeStatus.Failed("REJECTED");
            case 402 -> new ChargeStatus.Failed("INVALID_AMOUNT");
            case 404 -> new ChargeStatus.Failed("ACCOUNT_INVALID");
            case 406 -> status(ref); // referência já usada: é a mesma, nunca se gera outra
            case 407 -> new ChargeStatus.Failed("INSUFFICIENT_BALANCE");
            case 408 -> new ChargeStatus.Failed("BLOCKED");
            case 409 -> new ChargeStatus.Failed("AMOUNT_UNAVAILABLE");
            case 501, 502 -> new ChargeStatus.Failed("LIMIT_REACHED");
            default -> {
                // 400/405/422 = pedido mal formado; 500 = token inválido (configuração). Nada disto se resolve a tentar de novo.
                log.error("iMaliWay rejected the charge request as a configuration or request error (http={})", response.status());
                yield new ChargeStatus.Unreachable("http " + response.status());
            }
        };
    }

    @Override
    public ChargeStatus status(ChargeRef ref) {
        if (!configured()) {
            return new ChargeStatus.Unreachable("not configured");
        }
        Raw response;
        try {
            response = restClient.get()
                    .uri(uri -> uri.path("/payments/status")
                            .queryParam("payment_type", "push")
                            .queryParam("partner_transaction_id", ref.value())
                            .build())
                    .headers(this::authenticate)
                    .exchange((request, reply) -> new Raw(reply.getStatusCode().value(), read(reply.getBody())));
        } catch (RuntimeException ioProblem) {
            log.error("iMaliWay status request failed before a response (error={})", ioProblem.getClass().getSimpleName());
            return new ChargeStatus.Unreachable("transport");
        }
        return switch (response.status()) {
            case 200 -> fromBody(response.body());
            case 404 -> new ChargeStatus.NotFound();
            default -> {
                log.error("iMaliWay status request answered with an unexpected code (http={})", response.status());
                yield new ChargeStatus.Unreachable("http " + response.status());
            }
        };
    }

    @Override
    public Inbound receive(byte[] rawBody, Map<String, String> headers) {
        return webhookVerifier.receive(rawBody, headers);
    }

    private ChargeStatus fromBody(String body) {
        String state;
        try {
            JsonNode status = objectMapper.readTree(body).path("data").path("status");
            state = status.isTextual() ? status.asText().toUpperCase(Locale.ROOT) : "";
        } catch (IOException | RuntimeException unreadable) {
            return new ChargeStatus.Unreachable("unreadable response");
        }
        return switch (state) {
            case "PENDING" -> new ChargeStatus.Pending();
            case "SUCCESS" -> new ChargeStatus.Succeeded(clock.instant());
            case "FAILED" -> new ChargeStatus.Failed("REJECTED");
            case "EXPIRED" -> new ChargeStatus.Expired();
            default -> new ChargeStatus.Unreachable("unexpected status");
        };
    }

    private boolean configured() {
        return bearer != null
                && !ImaliwayProperties.blank(properties.clientId())
                && !ImaliwayProperties.blank(properties.storeAccount())
                && !ImaliwayProperties.blank(properties.baseUrl());
    }

    private void authenticate(HttpHeaders headers) {
        headers.set(HttpHeaders.AUTHORIZATION, "Bearer " + bearer);
        headers.set("X-Client-ID", properties.clientId());
        headers.setAccept(java.util.List.of(MediaType.APPLICATION_JSON));
    }

    private static String read(java.io.InputStream stream) {
        try {
            return new String(stream.readAllBytes(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            return "";
        }
    }

    private static RestClient buildRestClient(ImaliwayProperties properties) {
        HttpClient httpClient = HttpClient.newBuilder().connectTimeout(properties.httpTimeout()).build();
        JdkClientHttpRequestFactory factory = new JdkClientHttpRequestFactory(httpClient);
        factory.setReadTimeout(properties.httpTimeout());
        String base = ImaliwayProperties.blank(properties.baseUrl()) ? "http://unconfigured.invalid" : properties.baseUrl().trim();
        return RestClient.builder().baseUrl(base.endsWith("/") ? base.substring(0, base.length() - 1) : base)
                .requestFactory(factory).build();
    }

    /**
     * {@code privateKey} = {@code api_key} cifrada com a chave pública RSA da Paytek
     * (PKCS#1 v1.5), em Base64 — a codificação do texto cifrado não está documentada
     * (TODO-PAYTEK, ver o teste do mesmo nome). Calculado uma vez; {@code null} se faltar
     * a chave ou se a chave pública não for legível.
     */
    static String deriveBearer(String apiKey, String publicKeyPem) {
        if (ImaliwayProperties.blank(apiKey) || ImaliwayProperties.blank(publicKeyPem)) {
            return null;
        }
        try {
            String base64 = publicKeyPem.replace("\\n", "\n")
                    .replaceAll("-----[A-Z ]+-----", "").replaceAll("\\s", "");
            PublicKey key = KeyFactory.getInstance("RSA")
                    .generatePublic(new X509EncodedKeySpec(Base64.getDecoder().decode(base64)));
            Cipher cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding");
            cipher.init(Cipher.ENCRYPT_MODE, key);
            return Base64.getEncoder().encodeToString(cipher.doFinal(apiKey.getBytes(StandardCharsets.UTF_8)));
        } catch (GeneralSecurityException | IllegalArgumentException unusable) {
            log.error("iMaliWay public key is unusable; charges are disabled (error={})", unusable.getClass().getSimpleName());
            return null;
        }
    }

    private record Raw(int status, String body) {
    }
}
