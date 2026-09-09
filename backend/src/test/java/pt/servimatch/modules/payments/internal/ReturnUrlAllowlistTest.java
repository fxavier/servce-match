package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * O destino de regresso é entregue ao gateway como {@code success_url}; um
 * valor não validado é um redirecionamento aberto escolhido pelo cliente.
 * A comparação tem de ser de origem completa — os casos que interessam são
 * precisamente os que passariam num {@code endsWith} ou num {@code contains}.
 */
class ReturnUrlAllowlistTest {

    private static final String ORIGINS = "https://app.servimatch.pt,https://servimatch.pt";
    private static final String DEFAULT_URL = "https://app.servimatch.pt/prestador/subscricao";

    private final ReturnUrlAllowlist allowlist = new ReturnUrlAllowlist(ORIGINS, DEFAULT_URL);

    @Test
    void acceptsUrlOnAllowedOrigin() {
        assertThat(allowlist.isAllowed("https://app.servimatch.pt/prestador/subscricao?checkout=success")).isTrue();
    }

    @Test
    void acceptsSecondAllowedOrigin() {
        assertThat(allowlist.isAllowed("https://servimatch.pt/x")).isTrue();
    }

    @Test
    void acceptsExplicitDefaultPort() {
        assertThat(allowlist.isAllowed("https://app.servimatch.pt:443/x")).isTrue();
    }

    @Test
    void rejectsForeignOrigin() {
        assertThat(allowlist.isAllowed("https://evil.example.com/x")).isFalse();
    }

    @Test
    void rejectsSameHostOnAnotherScheme() {
        assertThat(allowlist.isAllowed("http://app.servimatch.pt/x")).isFalse();
    }

    @Test
    void rejectsSuffixLookalikeDomain() {
        // Passaria num endsWith("servimatch.pt") — é outro domínio.
        assertThat(allowlist.isAllowed("https://app.servimatch.pt.evil.com/x")).isFalse();
    }

    @Test
    void rejectsUserinfoDisguisingTheHost() {
        // O host real é evil.com; o texto antes do @ é userinfo, não o host.
        assertThat(allowlist.isAllowed("https://app.servimatch.pt@evil.com/x")).isFalse();
    }

    @Test
    void rejectsNonDefaultPortOnAllowedHost() {
        assertThat(allowlist.isAllowed("https://app.servimatch.pt:8443/x")).isFalse();
    }

    @Test
    void rejectsRelativeUrl() {
        assertThat(allowlist.isAllowed("/prestador/subscricao")).isFalse();
    }

    @Test
    void rejectsNonHttpScheme() {
        assertThat(allowlist.isAllowed("javascript:alert(1)")).isFalse();
    }

    @Test
    void rejectsBlankAndNull() {
        assertThat(allowlist.isAllowed(null)).isFalse();
        assertThat(allowlist.isAllowed("   ")).isFalse();
    }

    @Test
    void rejectsMalformedUrlWithoutThrowing() {
        assertThat(allowlist.isAllowed("https://[not a uri")).isFalse();
    }

    @Test
    void defaultReturnUrlIsItselfAllowed() {
        assertThat(allowlist.isAllowed(allowlist.defaultReturnUrl())).isTrue();
    }

    @Test
    void refusesToStartWhenDefaultReturnUrlIsNotAllowed() {
        // As duas definições são variáveis de ambiente independentes: sem esta
        // guarda, um destino por omissão fora da lista só se manifestaria em
        // produção, a meio de um pagamento.
        org.assertj.core.api.Assertions.assertThatThrownBy(
                        () -> new ReturnUrlAllowlist(ORIGINS, "https://outro.example.com/x"))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("origens permitidas");
    }
}
