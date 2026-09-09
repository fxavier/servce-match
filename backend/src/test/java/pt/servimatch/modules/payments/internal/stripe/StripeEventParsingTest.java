package pt.servimatch.modules.payments.internal.stripe;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;
import pt.servimatch.modules.payments.GatewayEvent;
import pt.servimatch.modules.payments.ReconciliationReference;
import pt.servimatch.modules.payments.internal.PaymentsProperties;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Tradução Stripe → domínio, a partir de <b>ficheiros</b> de payload
 * (`src/test/resources/stripe/`) em vez de JSON escrito em linha.
 *
 * <p>Substitui o antigo {@code StripePaymentGatewayTest}, cujo <i>stub</i>
 * devolvia um payload escrito à mão. Esse teste passava enquanto o adaptador
 * estava avariado, porque o payload e o código partilhavam a mesma suposição
 * errada — ver ADR-0016. Aqui o payload é um artefacto separado, substituível
 * por uma captura real sem tocar no teste.
 *
 * <p>O caso que interessa é {@link #renewalOnCurrentApiShapeResolvesTheSubscription()}:
 * falha contra o adaptador anterior a esta correção.
 */
class StripeEventParsingTest {

    private static final String SUBSCRIPTION_IN_FIXTURES = "sub_test_provider";
    private static final UUID OUR_SUBSCRIPTION_ID = UUID.fromString("11111111-2222-3333-4444-555555555555");

    private final StripePaymentGateway gateway = newGateway();

    private static StripePaymentGateway newGateway() {
        PaymentsProperties properties = new PaymentsProperties();
        properties.setStripeBaseUrl("http://localhost:1");
        properties.setStripeApiKey("sk_test_dummy");
        properties.setStripeWebhookSecret("whsec_test");
        properties.setStripeWebhookToleranceSeconds(300);
        return new StripePaymentGateway(RestClient.builder(), properties, new ObjectMapper());
    }

    private static byte[] fixture(String name) {
        try (InputStream in = StripeEventParsingTest.class.getResourceAsStream("/stripe/" + name)) {
            if (in == null) {
                throw new IllegalStateException("Fixture não encontrada: " + name);
            }
            return in.readAllBytes();
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    private GatewayEvent parse(String fixtureName) {
        return gateway.parseEvent(fixture(fixtureName), Map.of());
    }

    @Test
    void renewalOnCurrentApiShapeResolvesTheSubscription() {
        // A REGRESSÃO. Em 2025-03-31.basil o campo `subscription` foi REMOVIDO
        // do objeto Invoice. Lendo só a forma antiga, este identificador vinha
        // vazio, o evento não se correlacionava com nenhuma subscrição e era
        // descartado: o prestador continuava a ser cobrado e perdia
        // visibilidade no fim do período.
        GatewayEvent event = parse("invoice-payment-succeeded.basil.json");

        assertThat(event).isInstanceOf(GatewayEvent.PaymentSucceeded.class);
        GatewayEvent.PaymentSucceeded succeeded = (GatewayEvent.PaymentSucceeded) event;
        assertThat(succeeded.gatewaySubscriptionId()).contains(SUBSCRIPTION_IN_FIXTURES);
        assertThat(succeeded.amountCents()).isEqualTo(4500L);
        assertThat(succeeded.currency()).isEqualTo("EUR");
    }

    @Test
    void renewalOnLegacyApiShapeStillResolvesTheSubscription() {
        // Contas fixadas antes de Basil continuam a enviar a forma antiga.
        // Desenvolvimento, CI e produção não são criados no mesmo dia (ADR-0014).
        GatewayEvent event = parse("invoice-payment-succeeded.legacy.json");

        assertThat(event).isInstanceOf(GatewayEvent.PaymentSucceeded.class);
        assertThat(((GatewayEvent.PaymentSucceeded) event).gatewaySubscriptionId())
                .contains(SUBSCRIPTION_IN_FIXTURES);
    }

    @Test
    void renewalCarriesTheBillingPeriodFromTheInvoice() {
        GatewayEvent.PaymentSucceeded succeeded =
                (GatewayEvent.PaymentSucceeded) parse("invoice-payment-succeeded.basil.json");

        assertThat(succeeded.periodStart()).isEqualTo(Instant.ofEpochSecond(1757376000L));
        assertThat(succeeded.periodEnd()).isEqualTo(Instant.ofEpochSecond(1760054400L));
    }

    @Test
    void failedRenewalOnCurrentApiShapeResolvesTheSubscription() {
        // Mesmo defeito, outro caminho: sem correlação, ninguém chegava a
        // PAST_DUE e a janela de tolerância nunca começava.
        GatewayEvent event = parse("invoice-payment-failed.basil.json");

        assertThat(event).isInstanceOf(GatewayEvent.PaymentFailed.class);
        assertThat(((GatewayEvent.PaymentFailed) event).gatewaySubscriptionId())
                .contains(SUBSCRIPTION_IN_FIXTURES);
    }

    @Test
    void firstCycleCarriesOurSubscriptionIdAndTheGatewayIds() {
        GatewayEvent event = parse("checkout-session-completed.json");

        assertThat(event).isInstanceOf(GatewayEvent.PaymentSucceeded.class);
        GatewayEvent.PaymentSucceeded succeeded = (GatewayEvent.PaymentSucceeded) event;
        assertThat(succeeded.subscriptionId()).contains(OUR_SUBSCRIPTION_ID);
        assertThat(succeeded.gatewaySubscriptionId()).contains(SUBSCRIPTION_IN_FIXTURES);
    }

    @Test
    void upstreamCancellationIsRecognised() {
        GatewayEvent event = parse("customer-subscription-deleted.json");

        assertThat(event).isInstanceOf(GatewayEvent.SubscriptionCanceledUpstream.class);
        assertThat(((GatewayEvent.SubscriptionCanceledUpstream) event).gatewaySubscriptionId())
                .contains(SUBSCRIPTION_IN_FIXTURES);
    }

    @Test
    void unknownEventTypeIsUnrecognisedRatherThanAnError() {
        byte[] body = "{\"id\":\"evt_x\",\"type\":\"charge.dispute.created\",\"created\":1,\"data\":{\"object\":{}}}"
                .getBytes(StandardCharsets.UTF_8);

        assertThat(gateway.parseEvent(body, Map.of())).isInstanceOf(GatewayEvent.Unrecognized.class);
    }

    @Test
    void malformedPayloadIsRejected() {
        byte[] body = "not json at all {{{".getBytes(StandardCharsets.UTF_8);

        org.assertj.core.api.Assertions.assertThatThrownBy(() -> gateway.parseEvent(body, Map.of()))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void eventIdIsStableForIdempotency() {
        assertThat(gateway.peekEventId(fixture("invoice-payment-succeeded.basil.json")))
                .isEqualTo("evt_invoice_payment_succeeded_basil");
    }

    @Test
    void reconcilePrefersTheSubscriptionAndReadsItsPeriodAtItemLevel() throws Exception {
        // Basil removeu current_period_start/end do nível da subscrição e
        // passou-os para o nível do item. Sem período, a reconciliação recusa
        // corrigir uma divergência — logo, ler mal aqui desliga a correção.
        com.sun.net.httpserver.HttpServer server =
                com.sun.net.httpserver.HttpServer.create(new java.net.InetSocketAddress("localhost", 0), 0);
        server.createContext("/v1/subscriptions/" + SUBSCRIPTION_IN_FIXTURES, exchange -> {
            byte[] body = ("""
                    {"id":"sub_test_provider","object":"subscription","status":"active",
                     "items":{"object":"list","data":[{"id":"si_1",
                       "current_period_start":1757376000,"current_period_end":1760054400}]}}
                    """).getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        server.start();
        try {
            PaymentsProperties properties = new PaymentsProperties();
            properties.setStripeBaseUrl("http://localhost:" + server.getAddress().getPort());
            properties.setStripeApiKey("sk_test_dummy");
            StripePaymentGateway gatewayOnStub =
                    new StripePaymentGateway(RestClient.builder(), properties, new ObjectMapper());

            var state = gatewayOnStub.reconcile(
                    ReconciliationReference.of(SUBSCRIPTION_IN_FIXTURES, "cs_stale_session"));

            assertThat(state.status())
                    .isEqualTo(pt.servimatch.modules.payments.ReconciledPaymentState.Status.PAID);
            assertThat(state.hasPeriod()).isTrue();
            assertThat(state.currentPeriodEnd()).contains(Instant.ofEpochSecond(1760054400L));
        } finally {
            server.stop(0);
        }
    }

    @Test
    void reconcileWithoutAnyReferenceDoesNotCallTheGateway() {
        // Sem identificadores não há nada a consultar: UNKNOWN é "não sei",
        // não é divergência — e não deve inventar um pedido HTTP.
        assertThat(gateway.reconcile(ReconciliationReference.of(null, null)).status())
                .isEqualTo(pt.servimatch.modules.payments.ReconciledPaymentState.Status.UNKNOWN);
    }
}
