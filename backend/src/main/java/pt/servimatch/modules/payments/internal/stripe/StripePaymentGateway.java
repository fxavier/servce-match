package pt.servimatch.modules.payments.internal.stripe;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import pt.servimatch.modules.payments.CheckoutRequest;
import pt.servimatch.modules.payments.CheckoutResult;
import pt.servimatch.modules.payments.GatewayCode;
import pt.servimatch.modules.payments.GatewayEvent;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.modules.payments.ReconciledPaymentState;
import pt.servimatch.modules.payments.ReconciliationReference;
import pt.servimatch.modules.payments.internal.PaymentsProperties;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * Adaptador Stripe Billing (ADR-0007): cartão com renovação automática
 * nativa. O <b>ciclo de vida vem do gateway</b> — este adaptador só
 * traduz Stripe ↔ domínio, nunca decide sozinho quando uma subscrição
 * fica ativa (isso é sempre resultado de um webhook verificado, aplicado
 * pelo processador em {@code modules.billing}).
 *
 * <p>Checkout via <em>Checkout Session</em> em modo {@code subscription}
 * com {@code price_data} ad-hoc (sem depender de um {@code Price}
 * pré-criado no Stripe Dashboard, que exigiria mapear cada
 * {@code SubscriptionPlan} a um {@code stripe_price_id} — fora do schema
 * atual). {@code client_reference_id} carrega o nosso
 * {@code subscriptionId}, ecoado em {@code checkout.session.completed}.
 */
@Component
public class StripePaymentGateway implements PaymentGateway {

    private static final Logger log = LoggerFactory.getLogger(StripePaymentGateway.class);

    /**
     * Versão da API Stripe que este adaptador fala (ADR-0014). É uma
     * <b>constante do código</b>, não configuração: faz parte do contrato
     * que o {@code parseEvent} abaixo implementa, e mudá-la sem mudar o
     * <i>parsing</i> é exatamente o defeito que o ADR-0014 descreve.
     *
     * <p>Enviada em todos os pedidos de saída; o <i>endpoint</i> de webhook
     * na Stripe tem de estar configurado com esta mesma versão, para que a
     * forma dos objetos entregues seja a que aqui se lê.
     */
    static final String STRIPE_API_VERSION = "2025-03-31.basil";

    private final RestClient restClient;
    private final PaymentsProperties properties;
    private final ObjectMapper objectMapper;

    public StripePaymentGateway(RestClient.Builder restClientBuilder, PaymentsProperties properties, ObjectMapper objectMapper) {
        this.restClient = restClientBuilder.baseUrl(properties.stripeBaseUrl()).build();
        this.properties = properties;
        this.objectMapper = objectMapper;
    }

    @Override
    public GatewayCode code() {
        return GatewayCode.STRIPE;
    }

    @Override
    public CheckoutResult startCheckout(CheckoutRequest request) {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("mode", "subscription");
        form.add("client_reference_id", request.correlationToken());
        form.add("success_url", request.returnUrl() + (request.returnUrl().contains("?") ? "&" : "?") + "checkout=success");
        form.add("cancel_url", request.returnUrl() + (request.returnUrl().contains("?") ? "&" : "?") + "checkout=cancelled");
        form.add("line_items[0][quantity]", "1");
        form.add("line_items[0][price_data][currency]", request.currency().toLowerCase());
        form.add("line_items[0][price_data][unit_amount]", String.valueOf(request.amountCents()));
        form.add("line_items[0][price_data][recurring][interval]", "month");
        form.add("line_items[0][price_data][product_data][name]", request.planName());

        JsonNode session = restClient.post()
                .uri("/v1/checkout/sessions")
                .headers(this::authAndVersion)
                .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                .body(form)
                .retrieve()
                .body(JsonNode.class);

        String sessionId = text(session, "id");
        String url = text(session, "url");
        String customerId = text(session, "customer");
        return new CheckoutResult(url, null, customerId, null, sessionId);
    }

    @Override
    public boolean verifySignature(byte[] rawBody, Map<String, String> headers) {
        String header = headerIgnoreCase(headers, "Stripe-Signature");
        return StripeSignature.verify(rawBody, header, properties.stripeWebhookSecret(), properties.stripeWebhookToleranceSeconds());
    }

    @Override
    public String peekEventId(byte[] rawBody) {
        try {
            JsonNode node = objectMapper.readTree(rawBody);
            String id = text(node, "id");
            return id != null ? id : sha256(rawBody);
        } catch (Exception e) {
            return sha256(rawBody);
        }
    }

    @Override
    public GatewayEvent parseEvent(byte[] rawBody, Map<String, String> headers) {
        JsonNode event;
        try {
            event = objectMapper.readTree(rawBody);
        } catch (Exception e) {
            throw new IllegalArgumentException("Malformed Stripe event payload", e);
        }
        String eventId = text(event, "id");
        String type = text(event, "type");
        long createdEpoch = event.path("created").asLong(Instant.now().getEpochSecond());
        Instant occurredAt = Instant.ofEpochSecond(createdEpoch);
        JsonNode dataObject = event.path("data").path("object");

        return switch (type == null ? "" : type) {
            case "checkout.session.completed" -> {
                Optional<UUID> subscriptionId = parseUuid(text(dataObject, "client_reference_id"));
                Optional<String> gatewaySubscriptionId = Optional.ofNullable(text(dataObject, "subscription"));
                String paymentId = text(dataObject, "id");
                long amount = dataObject.path("amount_total").asLong(0);
                String currency = text(dataObject, "currency");
                yield new GatewayEvent.PaymentSucceeded(
                        eventId, subscriptionId, gatewaySubscriptionId, paymentId,
                        amount, currency == null ? "EUR" : currency.toUpperCase(),
                        occurredAt, occurredAt.plusSeconds(30L * 24 * 3600), occurredAt);
            }
            case "invoice.payment_succeeded" -> {
                Optional<String> gatewaySubscriptionId = invoiceSubscriptionId(dataObject);
                String paymentId = text(dataObject, "id");
                long amount = dataObject.path("amount_paid").asLong(0);
                String currency = text(dataObject, "currency");
                Instant periodStart = dataObject.path("period_start").isMissingNode() ? occurredAt
                        : Instant.ofEpochSecond(dataObject.path("period_start").asLong());
                Instant periodEnd = dataObject.path("period_end").isMissingNode() ? occurredAt.plusSeconds(30L * 24 * 3600)
                        : Instant.ofEpochSecond(dataObject.path("period_end").asLong());
                yield new GatewayEvent.PaymentSucceeded(
                        eventId, Optional.empty(), gatewaySubscriptionId, paymentId,
                        amount, currency == null ? "EUR" : currency.toUpperCase(), periodStart, periodEnd, occurredAt);
            }
            case "invoice.payment_failed" -> {
                Optional<String> gatewaySubscriptionId = invoiceSubscriptionId(dataObject);
                String paymentId = text(dataObject, "id");
                yield new GatewayEvent.PaymentFailed(eventId, Optional.empty(), gatewaySubscriptionId, paymentId, "invoice_payment_failed", occurredAt);
            }
            case "customer.subscription.deleted" -> {
                Optional<String> gatewaySubscriptionId = Optional.ofNullable(text(dataObject, "id"));
                yield new GatewayEvent.SubscriptionCanceledUpstream(eventId, Optional.empty(), gatewaySubscriptionId, occurredAt);
            }
            default -> new GatewayEvent.Unrecognized(eventId, type == null ? "unknown" : type, occurredAt);
        };
    }

    @Override
    public ReconciledPaymentState reconcile(ReconciliationReference reference) {
        // A subscrição é o objeto vivo: reflete o estado corrente (renovou,
        // falhou, foi cancelada). A Checkout Session é histórico congelado —
        // lê-se "paid" para sempre — e só serve enquanto ainda não há
        // subscrição do lado do gateway (checkout por concluir).
        Optional<String> subscriptionRef = reference.gatewaySubscriptionId();
        Optional<String> sessionRef = reference.latestGatewayPaymentId();
        if (subscriptionRef.isEmpty() && sessionRef.isEmpty()) {
            return new ReconciledPaymentState(ReconciledPaymentState.Status.UNKNOWN, Instant.now());
        }
        try {
            String path = subscriptionRef.isPresent()
                    ? "/v1/subscriptions/" + subscriptionRef.get()
                    : "/v1/checkout/sessions/" + sessionRef.get();
            JsonNode node = restClient.get()
                    .uri(path)
                    .headers(this::authAndVersion)
                    .retrieve()
                    .body(JsonNode.class);
            String status = text(node, "status");
            String paymentStatus = text(node, "payment_status");
            if ("complete".equals(status) || "paid".equals(paymentStatus) || "active".equals(status)) {
                return new ReconciledPaymentState(ReconciledPaymentState.Status.PAID, Instant.now(),
                        subscriptionPeriod(node, "current_period_start"),
                        subscriptionPeriod(node, "current_period_end"));
            }
            if ("canceled".equals(status) || "expired".equals(status)) {
                return new ReconciledPaymentState(ReconciledPaymentState.Status.CANCELED, Instant.now());
            }
            if ("past_due".equals(status) || "unpaid".equals(status)) {
                return new ReconciledPaymentState(ReconciledPaymentState.Status.FAILED, Instant.now());
            }
            return new ReconciledPaymentState(ReconciledPaymentState.Status.PENDING, Instant.now());
        } catch (Exception e) {
            log.warn("Stripe reconciliation lookup failed for reference (correlation_id present in MDC): {}", e.getMessage());
            return new ReconciledPaymentState(ReconciledPaymentState.Status.UNKNOWN, Instant.now());
        }
    }

    private void authAndVersion(org.springframework.http.HttpHeaders headers) {
        headers.setBasicAuth(properties.stripeApiKey(), "");
        headers.set("Stripe-Version", STRIPE_API_VERSION);
    }

    /**
     * Identificador da subscrição a partir de um objeto {@code Invoice}, nas
     * <b>duas</b> formas (ADR-0014).
     *
     * <p>Em {@code 2025-03-31.basil} a Stripe <b>removeu</b> o campo
     * {@code subscription} do {@code Invoice} e passou a expô-lo em
     * {@code parent.subscription_details.subscription}. Ler só a forma antiga
     * fazia com que <b>todas as renovações</b> ficassem sem correlação e
     * fossem descartadas — o prestador continuava a ser cobrado e perdia
     * visibilidade.
     *
     * <p>Lê-se a forma nova primeiro e recorre-se à antiga: o adaptador fica
     * correto quer aponte a uma conta fixada antes ou depois de Basil, o que
     * importa porque desenvolvimento, CI e produção não são criados no mesmo
     * dia.
     */
    private static Optional<String> invoiceSubscriptionId(JsonNode invoice) {
        JsonNode parent = invoice.path("parent");
        if ("subscription_details".equals(text(parent, "type")) || !parent.path("subscription_details").isMissingNode()) {
            String fromParent = text(parent.path("subscription_details"), "subscription");
            if (fromParent != null && !fromParent.isBlank()) {
                return Optional.of(fromParent);
            }
        }
        String legacy = text(invoice, "subscription");
        return legacy == null || legacy.isBlank() ? Optional.empty() : Optional.of(legacy);
    }

    /**
     * Período corrente de um objeto {@code Subscription}, nas duas formas
     * (ADR-0014, mesma regra de {@link #invoiceSubscriptionId}).
     *
     * <p>A mesma versão {@code 2025-03-31.basil} que moveu
     * {@code invoice.subscription} <b>removeu também</b>
     * {@code current_period_start}/{@code current_period_end} do nível da
     * subscrição, passando-os para o nível do item
     * ({@code items.data[].current_period_*}). Uma subscrição tem um item por
     * preço; com um único plano por subscrição, o primeiro item é o período da
     * subscrição.
     *
     * <p>Vazio se o objeto consultado não for uma subscrição (ex.: uma
     * <i>Checkout Session</i>) — quem chama não deve inventar um período.
     */
    private static Optional<Instant> subscriptionPeriod(JsonNode node, String field) {
        JsonNode firstItem = node.path("items").path("data").path(0);
        JsonNode atItemLevel = firstItem.path(field);
        if (atItemLevel.isIntegralNumber()) {
            return Optional.of(Instant.ofEpochSecond(atItemLevel.asLong()));
        }
        JsonNode legacy = node.path(field);
        return legacy.isIntegralNumber() ? Optional.of(Instant.ofEpochSecond(legacy.asLong())) : Optional.empty();
    }

    private static Optional<UUID> parseUuid(String raw) {
        if (raw == null || raw.isBlank()) {
            return Optional.empty();
        }
        try {
            return Optional.of(UUID.fromString(raw));
        } catch (IllegalArgumentException e) {
            return Optional.empty();
        }
    }

    private static String text(JsonNode node, String field) {
        if (node == null) {
            return null;
        }
        JsonNode value = node.get(field);
        return value == null || value.isNull() ? null : value.asText();
    }

    private static String headerIgnoreCase(Map<String, String> headers, String name) {
        for (Map.Entry<String, String> entry : headers.entrySet()) {
            if (entry.getKey().equalsIgnoreCase(name)) {
                return entry.getValue();
            }
        }
        return null;
    }

    private static String sha256(byte[] bytes) {
        try {
            java.security.MessageDigest digest = java.security.MessageDigest.getInstance("SHA-256");
            return java.util.HexFormat.of().formatHex(digest.digest(bytes));
        } catch (Exception e) {
            return UUID.randomUUID().toString();
        }
    }
}
