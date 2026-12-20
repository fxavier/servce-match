package pt.servimatch.modules.payments.internal;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayFixtures;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayPaymentGateway;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayProperties;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Critérios não negociáveis do webhook (CLAUDE.md §4) contra Postgres real e o
 * adaptador <b>real</b> (HMAC de produção), com corpos "documentados, não capturados".
 */
class WebhookIngestServiceIntegrationTest {

    private static final String HMAC_KEY = "placeholder-hmac-key-for-tests";

    private final PaymentsHarness h = new PaymentsHarness();
    private final ImaliwayPaymentGateway real = new ImaliwayPaymentGateway(
            new ImaliwayProperties("http://localhost:1", "c", "", "", "", HMAC_KEY, Duration.ofMinutes(5), Duration.ofSeconds(1)),
            new ObjectMapper(), h.clock);
    private final WebhookIngestService ingest = h.ingestWith(real);

    @AfterEach
    void close() {
        h.close();
    }

    private ChargeRef push(Subscription subscription) {
        h.charging.charge(subscription.id());
        return h.liveRefOf(subscription.id());
    }

    private String body(String type, ChargeRef ref) {
        return "{\"type\":\"" + type + "\",\"data\":{\"partner_transaction_id\":\"" + ref + "\"}}";
    }

    private IngestOutcome.Result deliver(String eventId, String body) {
        return ingest.ingest("imaliway", body.getBytes(StandardCharsets.UTF_8),
                ImaliwayFixtures.signedHeaders(HMAC_KEY, eventId, h.clock.instant().getEpochSecond(), body)).result();
    }

    private long rows(String eventId) {
        return h.eventRepository.countByGatewayAndRawEventId("imaliway", eventId);
    }

    @Test
    void aVerifiedSuccessActivatesFromTheWebhookTimestampAndMarksTheEventProcessed() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        String eventId = "evt-" + UUID.randomUUID();

        assertThat(deliver(eventId, body("payment.success", ref))).isEqualTo(IngestOutcome.Result.PROCESSED);

        Subscription active = h.reload(subscription.id());
        assertThat(active.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        Instant paidAt = Instant.ofEpochSecond(h.clock.instant().getEpochSecond());
        assertThat(active.currentPeriodStart()).isEqualTo(paidAt);
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
        assertThat(h.jdbc.sql("SELECT processing_status FROM payment_gateway_event WHERE raw_event_id = :id")
                .param("id", eventId).query(String.class).single()).isEqualTo("PROCESSED");
    }

    @Test
    void aStatusOnlyInDataStatusIsStoredWithANormalisedTypeSoReprocessingCanMapIt() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        String eventId = "evt-" + UUID.randomUUID();

        String body = "{\"data\":{\"status\":\"SUCCESS\",\"partner_transaction_id\":\"" + ref + "\"}}";
        ChargeOutcomeApplier broken = new ChargeOutcomeApplier(h.payments, h.lifecycle, h.clock) {
            @Override
            public void apply(ChargeRef r, pt.servimatch.modules.payments.ChargeStatus s) {
                throw new IllegalStateException("database down");
            }
        };
        new WebhookIngestService(Map.of("imaliway", real), h.eventRepository, h.payments, broken, new ObjectMapper())
                .ingest("imaliway", body.getBytes(StandardCharsets.UTF_8),
                        ImaliwayFixtures.signedHeaders(HMAC_KEY, eventId, h.clock.instant().getEpochSecond(), body));

        assertThat(h.jdbc.sql("SELECT event_type FROM payment_gateway_event WHERE raw_event_id = :id")
                .param("id", eventId).query(String.class).single()).isEqualTo("payment.success");
        h.jdbc.sql("UPDATE payment_gateway_event SET received_at = received_at - interval '10 minutes' WHERE raw_event_id = :id")
                .param("id", eventId).update();
        h.reconciliation().reconcile();

        assertThat(status(eventId)).isEqualTo("PROCESSED");
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
    }

    @Test
    void aDuplicateDeliveryIsANoOp() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        String eventId = "evt-" + UUID.randomUUID();
        String body = body("payment.success", ref);

        assertThat(deliver(eventId, body)).isEqualTo(IngestOutcome.Result.PROCESSED);
        assertThat(deliver(eventId, body)).isEqualTo(IngestOutcome.Result.DUPLICATE);

        assertThat(rows(eventId)).isEqualTo(1);
        assertThat(h.eventsOf(SubscriptionActivated.class)).hasSize(1);
    }

    @Test
    void anInvalidSignatureIsQuarantinedWithoutEffectAndDoesNotBlockTheGenuineEvent() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        String eventId = "evt-" + UUID.randomUUID();
        String body = body("payment.success", ref);

        IngestOutcome forged = ingest.ingest("imaliway", body.getBytes(StandardCharsets.UTF_8), Map.of(
                "X-Webhook-Id", eventId, "X-Webhook-Timestamp", Long.toString(h.clock.instant().getEpochSecond()),
                "X-Webhook-Signature", "sha256=deadbeef"));

        assertThat(forged.result()).isEqualTo(IngestOutcome.Result.UNAUTHORIZED);
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(h.payment(ref).status()).isEqualTo("PENDING");
        assertThat(rows(eventId)).isZero();
        // M2: do webhook não autenticado guarda-se só o SHA-256 e o tamanho, nunca o corpo.
        String payload = h.jdbc.sql("SELECT payload::text FROM payment_gateway_event WHERE signature_verified = false AND error_detail LIKE :like")
                .param("like", "%" + eventId + "%").query(String.class).single();
        assertThat(payload).contains("sha256").contains("size").doesNotContain(ref.value()).doesNotContain("payment.success");
        assertThat(h.jdbc.sql("SELECT count(*) FROM payment_gateway_event WHERE signature_verified = false AND error_detail LIKE :like")
                .param("like", "%" + eventId + "%").query(Long.class).single()).isEqualTo(1);

        assertThat(deliver(eventId, body)).isEqualTo(IngestOutcome.Result.PROCESSED);
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void aStaleTimestampIsRejectedEvenWithAValidSignature() {
        Subscription subscription = h.pending(4500);
        String body = body("payment.success", push(subscription));
        long old = h.clock.instant().minus(Duration.ofMinutes(10)).getEpochSecond();

        IngestOutcome outcome = ingest.ingest("imaliway", body.getBytes(StandardCharsets.UTF_8),
                ImaliwayFixtures.signedHeaders(HMAC_KEY, "evt-" + UUID.randomUUID(), old, body));

        assertThat(outcome.result()).isEqualTo(IngestOutcome.Result.UNAUTHORIZED);
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void aMalformedBodyWithAValidSignatureIsABadRequestNotAServerError() {
        assertThat(deliver("evt-" + UUID.randomUUID(), "not json at all {{{")).isEqualTo(IngestOutcome.Result.BAD_REQUEST);
    }

    @Test
    void anUnknownGatewayIsRejected() {
        assertThat(ingest.ingest("stripe", new byte[0], Map.of()).result()).isEqualTo(IngestOutcome.Result.UNKNOWN_GATEWAY);
    }

    @Test
    void aFailedFirstPaymentMarksThePaymentFailedAndLeavesThePendingSubscriptionPending() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);

        deliver("evt-" + UUID.randomUUID(), body("payment.failed", ref));

        assertThat(h.payment(ref).status()).isEqualTo("FAILED");
        Subscription after = h.reload(subscription.id());
        assertThat(after.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(after.graceEndsAt()).isNull();
    }

    @Test
    void outOfOrderEventsNeverRegressTheState() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);

        deliver("evt-" + UUID.randomUUID(), body("payment.success", ref));
        deliver("evt-" + UUID.randomUUID(), body("payment.failed", ref));
        deliver("evt-" + UUID.randomUUID(), body("PAYMENT.PENDING", ref));

        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
    }

    @Test
    void anEventWithoutOurReferenceStaysReceivedAndAnUnknownReferenceIsIgnored() {
        Subscription subscription = h.pending(4500);
        push(subscription);
        String uncorrelated = "evt-" + UUID.randomUUID();
        String unknown = "evt-" + UUID.randomUUID();

        assertThat(deliver(uncorrelated, "{\"type\":\"payment.success\",\"data\":{\"payment_id\":\"p-1\"}}"))
                .isEqualTo(IngestOutcome.Result.PROCESSED);
        assertThat(deliver(unknown, body("payment.success", new ChargeRef("ZZZZZZZZZZZZ")))).isEqualTo(IngestOutcome.Result.PROCESSED);

        assertThat(status(uncorrelated)).isEqualTo("RECEIVED");
        assertThat(status(unknown)).isEqualTo("IGNORED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void aProcessingFailureLeavesTheEventFailedAndReconciliationRetriesIt() {
        Subscription subscription = h.pending(4500);
        ChargeRef ref = push(subscription);
        ChargeOutcomeApplier broken = new ChargeOutcomeApplier(h.payments, h.lifecycle, h.clock) {
            @Override
            public void apply(ChargeRef r, pt.servimatch.modules.payments.ChargeStatus s) {
                throw new IllegalStateException("database down");
            }
        };
        WebhookIngestService failing = new WebhookIngestService(Map.of("imaliway", real), h.eventRepository, h.payments,
                broken, new ObjectMapper());
        String eventId = "evt-" + UUID.randomUUID();
        String body = body("payment.success", ref);

        IngestOutcome outcome = failing.ingest("imaliway", body.getBytes(StandardCharsets.UTF_8),
                ImaliwayFixtures.signedHeaders(HMAC_KEY, eventId, h.clock.instant().getEpochSecond(), body));

        assertThat(outcome.result()).isEqualTo(IngestOutcome.Result.PROCESSED);
        assertThat(status(eventId)).isEqualTo("FAILED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.PENDING);

        // Passou tempo: o evento tem de ser mais antigo do que a janela mínima de retentativa.
        h.jdbc.sql("UPDATE payment_gateway_event SET received_at = received_at - interval '10 minutes' WHERE raw_event_id = :id")
                .param("id", eventId).update();
        h.reconciliation().reconcile();

        assertThat(status(eventId)).isEqualTo("PROCESSED");
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    private String status(String eventId) {
        return h.jdbc.sql("SELECT processing_status FROM payment_gateway_event WHERE raw_event_id = :id")
                .param("id", eventId).query(String.class).single();
    }
}
