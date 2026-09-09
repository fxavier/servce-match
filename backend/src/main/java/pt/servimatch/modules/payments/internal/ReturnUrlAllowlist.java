package pt.servimatch.modules.payments.internal;

import java.net.URI;
import java.util.List;
import java.util.Locale;
import java.util.Arrays;

/**
 * Lista de origens permitidas para o <b>destino de regresso</b> enviado ao
 * gateway como {@code success_url}/{@code cancel_url}.
 *
 * <p>O destino chega no corpo de {@code POST /v1/subscriptions}, escolhido
 * pelo cliente, e é entregue a um terceiro que redireciona o utilizador para
 * lá. Aceitá-lo sem validação é entregar ao gateway um redirecionamento
 * arbitrário controlado por quem faz o pedido. A recusa é <b>explícita</b>
 * (422): substituir em silêncio pelo destino por omissão esconderia um
 * cliente mal configurado.
 *
 * <p>A comparação é de <b>origem completa</b> — esquema, host e porta — nunca
 * por sufixo de domínio: {@code app.servimatch.pt.evil.com} tem sufixo
 * comum e não é a mesma origem, e {@code https://app.servimatch.pt@evil.com}
 * tem host {@code evil.com}. Ambos são recusados por comparação de origem,
 * e ambos passariam num {@code endsWith}.
 */
public final class ReturnUrlAllowlist {

    private final List<String> allowedOrigins;
    private final String defaultReturnUrl;

    public ReturnUrlAllowlist(String commaSeparatedOrigins, String defaultReturnUrl) {
        this.allowedOrigins = Arrays.stream((commaSeparatedOrigins == null ? "" : commaSeparatedOrigins).split(","))
                .map(String::trim)
                .filter(origin -> !origin.isEmpty())
                .map(ReturnUrlAllowlist::originOf)
                .filter(java.util.Objects::nonNull)
                .toList();
        this.defaultReturnUrl = defaultReturnUrl;
        // As duas definições são variáveis de ambiente independentes e podem
        // divergir. Um destino por omissão fora da lista permitida enviaria o
        // utilizador para uma origem que este mesmo servidor recusaria — falha
        // no arranque, não em produção a meio de um pagamento.
        if (!isAllowed(defaultReturnUrl)) {
            throw new IllegalStateException(
                    "Destino de regresso por omissão não pertence às origens permitidas: "
                            + defaultReturnUrl + " (permitidas: " + allowedOrigins + ")");
        }
    }

    /** Destino usado quando o pedido não indica nenhum. Faz parte da lista permitida por construção. */
    public String defaultReturnUrl() {
        return defaultReturnUrl;
    }

    public boolean isAllowed(String url) {
        String origin = originOf(url);
        return origin != null && allowedOrigins.contains(origin);
    }

    /**
     * Origem normalizada ({@code esquema://host:porta}) ou {@code null} se o
     * valor não for um URL absoluto utilizável. A porta por omissão do
     * esquema é explicitada para que {@code https://x} e {@code https://x:443}
     * sejam a mesma origem.
     */
    private static String originOf(String raw) {
        if (raw == null || raw.isBlank()) {
            return null;
        }
        try {
            URI uri = URI.create(raw.trim());
            if (!uri.isAbsolute() || uri.getScheme() == null || uri.getHost() == null) {
                return null;
            }
            String scheme = uri.getScheme().toLowerCase(Locale.ROOT);
            int port = uri.getPort() == -1 ? defaultPort(scheme) : uri.getPort();
            if (port == -1) {
                return null;
            }
            return scheme + "://" + uri.getHost().toLowerCase(Locale.ROOT) + ":" + port;
        } catch (IllegalArgumentException notAUri) {
            return null;
        }
    }

    private static int defaultPort(String scheme) {
        return switch (scheme) {
            case "https" -> 443;
            case "http" -> 80;
            default -> -1;
        };
    }
}
