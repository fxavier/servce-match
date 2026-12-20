package pt.servimatch.modules.payments.internal.imaliway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.TreeMap;

/**
 * Verificação e interpretação de um webhook do iMaliWay, <b>fundidas</b>
 * (ADR-0018 D12): a ordem é fixa e nada devolve estado antes de assinatura e
 * <i>timestamp</i> estarem verificados.
 *
 * <ol>
 *   <li>segredo configurado (senão: rejeita — falha fechada);</li>
 *   <li>HMAC-SHA256 sobre {@code timestamp + "." + corpo em bruto} (os bytes
 *       exatos), comparação em tempo constante;</li>
 *   <li>{@code |agora − timestamp| ≤ tolerância} nos dois sentidos;</li>
 *   <li>só então se lê o JSON.</li>
 * </ol>
 *
 * <p>O que a documentação não diz está assinalado {@code TODO-PAYTEK} e tem teste
 * com esse nome: formato do <i>timestamp</i> (aqui: segundos Unix), prefixo
 * {@code sha256=} (opcional), correlação (o exemplo documentado não traz
 * {@code partner_transaction_id}) e a unidade de {@code amount} (por isso o
 * montante do webhook <b>não</b> é lido).
 */
final class ImaliwayWebhookVerifier {

    private static final Logger log = LoggerFactory.getLogger(ImaliwayWebhookVerifier.class);

    private static final String SIGNATURE_PREFIX = "sha256=";
    private static final int MAX_EVENT_ID_LENGTH = 200;
    private static final int MAX_HINT_LENGTH = 100;

    private final String secret;
    private final Duration tolerance;
    private final Clock clock;
    private final ObjectMapper objectMapper;

    ImaliwayWebhookVerifier(String secret, Duration tolerance, Clock clock, ObjectMapper objectMapper) {
        this.secret = secret;
        this.tolerance = tolerance;
        this.clock = clock;
        this.objectMapper = objectMapper;
    }

    Inbound receive(byte[] rawBody, Map<String, String> headers) {
        Map<String, String> h = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
        if (headers != null) {
            headers.forEach((name, value) -> {
                if (name != null && value != null) {
                    h.put(name, value);
                }
            });
        }
        String hint = hint(h.get("X-Webhook-Id"));
        if (ImaliwayProperties.blank(secret)) {
            log.error("iMaliWay webhook secret is not configured; every webhook is rejected");
            return new Inbound.Rejected("not configured", hint);
        }
        String timestamp = h.get("X-Webhook-Timestamp");
        String signature = h.get("X-Webhook-Signature");
        if (rawBody == null || ImaliwayProperties.blank(timestamp) || ImaliwayProperties.blank(signature)) {
            return new Inbound.Rejected("missing signature headers", hint);
        }
        if (!signatureMatches(rawBody, timestamp.trim(), signature.trim())) {
            return new Inbound.Rejected("invalid signature", hint);
        }
        Optional<Instant> sentAt = parseUnixSeconds(timestamp.trim());
        if (sentAt.isEmpty() || outsideTolerance(sentAt.get())) {
            return new Inbound.Rejected("stale or unreadable timestamp", hint);
        }
        return parse(rawBody, h.get("X-Webhook-Id"), sentAt.get());
    }

    private boolean signatureMatches(byte[] rawBody, String timestamp, String provided) {
        String hex = provided.regionMatches(true, 0, SIGNATURE_PREFIX, 0, SIGNATURE_PREFIX.length())
                ? provided.substring(SIGNATURE_PREFIX.length()) : provided;
        byte[] expected = hmacHex(timestamp, rawBody).getBytes(StandardCharsets.US_ASCII);
        byte[] actual = hex.trim().toLowerCase(Locale.ROOT).getBytes(StandardCharsets.US_ASCII);
        return MessageDigest.isEqual(expected, actual);
    }

    private String hmacHex(String timestamp, byte[] rawBody) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            mac.update(timestamp.getBytes(StandardCharsets.UTF_8));
            mac.update((byte) '.');
            return HexFormat.of().formatHex(mac.doFinal(rawBody));
        } catch (java.security.GeneralSecurityException e) {
            throw new IllegalStateException("HmacSHA256 unavailable", e);
        }
    }

    private static Optional<Instant> parseUnixSeconds(String timestamp) {
        try {
            return Optional.of(Instant.ofEpochSecond(Long.parseLong(timestamp)));
        } catch (NumberFormatException | java.time.DateTimeException e) {
            return Optional.empty();
        }
    }

    private boolean outsideTolerance(Instant sentAt) {
        return Duration.between(sentAt, clock.instant()).abs().compareTo(tolerance) > 0;
    }

    private Inbound parse(byte[] rawBody, String headerEventId, Instant sentAt) {
        JsonNode root;
        try {
            root = objectMapper.readTree(rawBody);
        } catch (IOException e) {
            return new Inbound.Rejected(Inbound.MALFORMED, hint(headerEventId));
        }
        if (root == null || !root.isObject()) {
            return new Inbound.Rejected(Inbound.MALFORMED, hint(headerEventId));
        }
        // O id do corpo está coberto pela assinatura; o cabeçalho só como alternativa.
        // TODO-PAYTEK: confirmar se X-Webhook-Id é assinado e qual dos dois é o id canónico.
        String bodyId = text(root, "id");
        String eventId = !ImaliwayProperties.blank(bodyId) ? bodyId.trim()
                : (ImaliwayProperties.blank(headerEventId) ? null : headerEventId.trim());
        if (eventId == null || eventId.isBlank() || eventId.length() > MAX_EVENT_ID_LENGTH) {
            return new Inbound.Rejected(Inbound.MALFORMED, null);
        }
        JsonNode data = root.path("data");
        String type = text(root, "type") == null ? "" : text(root, "type").toLowerCase(Locale.ROOT);
        ChargeStatus status = statusFor(type, text(data, "status"), sentAt);
        return new Inbound.Verified(eventId, correlate(data), status, sentAt, canonicalType(status, type));
    }

    /** O tipo guardado tem de permitir reprocessar: quando o estado veio de {@code data.status}, normaliza-se. */
    private static String canonicalType(ChargeStatus status, String rawType) {
        return switch (status) {
            case ChargeStatus.Succeeded s -> "payment.success";
            case ChargeStatus.Failed f -> "payment.failed";
            case ChargeStatus.Pending p -> "payment.pending";
            case ChargeStatus.Expired e -> "payment.expired";
            default -> rawType;
        };
    }

    private static ChargeStatus statusFor(String type, String dataStatus, Instant at) {
        ChargeStatus byType = switch (type) {
            case "payment.success" -> new ChargeStatus.Succeeded(at);
            case "payment.failed" -> new ChargeStatus.Failed("REJECTED");
            case "payment.pending" -> new ChargeStatus.Pending();
            case "payment.expired" -> new ChargeStatus.Expired();
            default -> null;
        };
        if (byType != null) {
            return byType;
        }
        String fallback = dataStatus == null ? "" : dataStatus.toUpperCase(Locale.ROOT);
        return switch (fallback) {
            case "SUCCESS" -> new ChargeStatus.Succeeded(at);
            case "FAILED" -> new ChargeStatus.Failed("REJECTED");
            case "PENDING" -> new ChargeStatus.Pending();
            case "EXPIRED" -> new ChargeStatus.Expired();
            default -> new ChargeStatus.Unreachable("unrecognized event type");
        };
    }

    private static Optional<ChargeRef> correlate(JsonNode data) {
        for (String field : new String[] {"partner_transaction_id", "transaction_id"}) {
            String value = text(data, field);
            if (ChargeRef.isValid(value)) {
                return Optional.of(new ChargeRef(value));
            }
        }
        return Optional.empty();
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isTextual() ? value.asText() : null;
    }

    /** O id alegado por um remetente ainda não autenticado é só auditoria: truncado e nunca usado como chave. */
    private static String hint(String alleged) {
        if (alleged == null) {
            return null;
        }
        return alleged.length() <= MAX_HINT_LENGTH ? alleged : alleged.substring(0, MAX_HINT_LENGTH);
    }
}
