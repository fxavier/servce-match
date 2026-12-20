package pt.servimatch.modules.payments.internal;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayPaymentGateway;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayProperties;

import java.time.Clock;
import java.time.Duration;

/**
 * Liga o único gateway (ADR-0018 D3). A identidade do gateway é o nome do bean
 * ({@code imaliway}), que é também o segmento de caminho de
 * {@code POST /v1/webhooks/payments/{gateway}}.
 *
 * <p>Toda a configuração vem de <b>variáveis de ambiente</b> (nunca de ficheiros do
 * repositório; CLAUDE.md §4). A ausência de credenciais não impede o arranque —
 * o adaptador falha fechado no uso. Variáveis: {@code IMALIWAY_BASE_URL},
 * {@code IMALIWAY_CLIENT_ID}, {@code IMALIWAY_API_KEY}, {@code IMALIWAY_PUBLIC_KEY} (PEM),
 * {@code IMALIWAY_STORE_ACCOUNT}, {@code IMALIWAY_WEBHOOK_SECRET},
 * {@code IMALIWAY_PUSH_TTL} (omissão e teto: 15 min, ver {@link PaymentsProperties}),
 * {@code IMALIWAY_WEBHOOK_TOLERANCE} (omissão 5 min, teto 10 min: falha o arranque), {@code IMALIWAY_HTTP_TIMEOUT}
 * (omissão 10 s).
 */
@Configuration
public class PaymentsConfiguration {

    @Bean
    public PaymentsProperties paymentsProperties(@Value("${IMALIWAY_PUSH_TTL:}") String pushTtl) {
        return PaymentsProperties.of(pushTtl == null || pushTtl.isBlank() ? null : Duration.parse(pushTtl.trim()));
    }

    @Bean
    public ImaliwayProperties imaliwayProperties(
            @Value("${IMALIWAY_BASE_URL:https://paytek-africa.net:11901/api/partners/imaliway/v2}") String baseUrl,
            @Value("${IMALIWAY_CLIENT_ID:}") String clientId,
            @Value("${IMALIWAY_API_KEY:}") String apiKey,
            @Value("${IMALIWAY_PUBLIC_KEY:}") String publicKey,
            @Value("${IMALIWAY_STORE_ACCOUNT:}") String storeAccount,
            @Value("${IMALIWAY_WEBHOOK_SECRET:}") String webhookSecret,
            @Value("${IMALIWAY_WEBHOOK_TOLERANCE:PT5M}") Duration webhookTolerance,
            @Value("${IMALIWAY_HTTP_TIMEOUT:PT10S}") Duration httpTimeout,
            Environment environment) {
        // As credenciais viajam neste URL: só HTTP em local/dev/test (falha o arranque, nunca em silêncio).
        if (baseUrl == null || !baseUrl.trim().toLowerCase(java.util.Locale.ROOT).startsWith("https://")) {
            if (!environment.acceptsProfiles(Profiles.of("local", "dev", "test"))) {
                throw new IllegalStateException("IMALIWAY_BASE_URL must use https outside the local, dev and test profiles");
            }
        }
        return new ImaliwayProperties(baseUrl, clientId, apiKey, publicKey, storeAccount, webhookSecret,
                webhookTolerance, httpTimeout);
    }

    @Bean("imaliway")
    public PaymentGateway imaliwayPaymentGateway(ImaliwayProperties properties, ObjectMapper objectMapper) {
        return new ImaliwayPaymentGateway(properties, objectMapper, Clock.systemUTC());
    }
}
