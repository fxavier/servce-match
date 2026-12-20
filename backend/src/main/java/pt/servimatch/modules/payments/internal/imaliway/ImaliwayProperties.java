package pt.servimatch.modules.payments.internal.imaliway;

import java.time.Duration;

/**
 * Configuração do iMaliWay (Paytek), <b>só por variáveis de ambiente</b>
 * (CLAUDE.md §4) — ver {@code PaymentsConfiguration} para os nomes. Os campos
 * sensíveis nunca aparecem em {@link #toString()}. Qualquer um em falta deixa o
 * adaptador a falhar fechado (nunca no arranque): {@code requestCharge} devolve
 * {@code Unreachable("not configured")} e {@code receive} rejeita.
 *
 * @param baseUrl          base da API (pergunta em aberto à Paytek: documentação vs. página inicial)
 * @param clientId         {@code X-Client-ID}
 * @param apiKey           chave da API, cifrada com a chave pública da Paytek para formar o {@code privateKey}
 * @param publicKeyPem     chave pública RSA da Paytek (PEM)
 * @param storeAccount     conta de loja do comerciante (9 dígitos), {@code store_account_number}
 * @param webhookSecret    segredo HMAC dos webhooks
 * @param webhookTolerance janela máxima entre o {@code X-Webhook-Timestamp} e agora (omissão 5 min)
 * @param httpTimeout      limite de ligação e de leitura
 */
public record ImaliwayProperties(
        String baseUrl,
        String clientId,
        String apiKey,
        String publicKeyPem,
        String storeAccount,
        String webhookSecret,
        Duration webhookTolerance,
        Duration httpTimeout) {

    /** Teto da tolerância do {@code X-Webhook-Timestamp}: uma janela larga alarga o tempo de replay de um corpo capturado. */
    public static final Duration MAX_WEBHOOK_TOLERANCE = Duration.ofMinutes(10);

    public ImaliwayProperties {
        webhookTolerance = webhookTolerance == null ? Duration.ofMinutes(5) : webhookTolerance;
        if (webhookTolerance.isNegative() || webhookTolerance.isZero() || webhookTolerance.compareTo(MAX_WEBHOOK_TOLERANCE) > 0) {
            throw new IllegalArgumentException("IMALIWAY_WEBHOOK_TOLERANCE must be positive and at most " + MAX_WEBHOOK_TOLERANCE);
        }
        httpTimeout = httpTimeout == null ? Duration.ofSeconds(10) : httpTimeout;
    }

    private static String state(String value) {
        return blank(value) ? "unset" : "set";
    }

    static boolean blank(String value) {
        return value == null || value.isBlank();
    }

    @Override
    public String toString() {
        return String.format("ImaliwayProperties[baseUrl=%s, clientId=%s, apiKey=%s, publicKey=%s, storeAccount=%s, webhookSecret=%s, webhookTolerance=%s, httpTimeout=%s]",
                baseUrl, state(clientId), state(apiKey), state(publicKeyPem), state(storeAccount), state(webhookSecret),
                webhookTolerance, httpTimeout);
    }
}
