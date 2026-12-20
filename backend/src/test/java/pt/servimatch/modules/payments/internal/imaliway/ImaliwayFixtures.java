package pt.servimatch.modules.payments.internal.imaliway;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.HexFormat;
import java.util.Map;

/**
 * Carrega as fixtures de {@code src/test/resources/imaliway} (documentadas, não
 * capturadas — ver o README dessa pasta) e assina corpos como o iMaliWay o faz,
 * para os testes de webhook.
 */
public final class ImaliwayFixtures {

    private ImaliwayFixtures() {
    }

    public static String read(String name) {
        try (InputStream in = ImaliwayFixtures.class.getResourceAsStream("/imaliway/" + name)) {
            if (in == null) {
                throw new IllegalArgumentException("Missing fixture " + name);
            }
            return new String(in.readAllBytes(), StandardCharsets.UTF_8).strip();
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    /** HMAC-SHA256 hex de {@code timestamp + "." + body} com {@code secret}. */
    public static String hmac(String secret, String timestamp, String body) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal((timestamp + "." + body).getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    /** Cabeçalhos de um webhook assinado como a documentação descreve ({@code sha256=<hex>}). */
    public static Map<String, String> signedHeaders(String secret, String eventId, long epochSeconds, String body) {
        String timestamp = Long.toString(epochSeconds);
        return Map.of(
                "X-Webhook-Id", eventId,
                "X-Webhook-Timestamp", timestamp,
                "X-Webhook-Signature", "sha256=" + hmac(secret, timestamp, body));
    }
}
