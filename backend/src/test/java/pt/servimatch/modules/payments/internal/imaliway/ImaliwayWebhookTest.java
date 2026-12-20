package pt.servimatch.modules.payments.internal.imaliway;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * {@code receive}: assinatura, <i>timestamp</i> e <i>parsing</i> fundidos. O corpo
 * "documentado, não capturado" vem de {@code src/test/resources/imaliway}; nada
 * aqui autoriza produção (ADR-0016). Os pontos que a documentação não fecha têm
 * teste {@code TODO_PAYTEK_*}.
 */
class ImaliwayWebhookTest {

    private static final Instant NOW = Instant.parse("2026-12-19T10:00:00Z");
    private static final String HMAC_KEY = "placeholder-hmac-key-for-tests";

    private final ImaliwayPaymentGateway gateway = gatewayWith(HMAC_KEY);

    private static ImaliwayPaymentGateway gatewayWith(String hmacKey) {
        return new ImaliwayPaymentGateway(new ImaliwayProperties("http://localhost:1", "client", "", "", "", hmacKey,
                Duration.ofMinutes(5), Duration.ofSeconds(1)), new ObjectMapper(), Clock.fixed(NOW, ZoneOffset.UTC));
    }

    private static byte[] bytes(String body) {
        return body.getBytes(StandardCharsets.UTF_8);
    }

    private Inbound receive(String body, long timestamp) {
        return gateway.receive(bytes(body), ImaliwayFixtures.signedHeaders(HMAC_KEY, "evt-1", timestamp, body));
    }

    private static void assertRejected(Inbound inbound) {
        assertThat(inbound).isInstanceOf(Inbound.Rejected.class);
    }

    @Test
    void aValidlySignedSuccessIsVerifiedAndCarriesTheTimestampAsOccurredAt() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        Inbound inbound = receive(body, NOW.getEpochSecond());

        assertThat(inbound).isInstanceOf(Inbound.Verified.class);
        Inbound.Verified verified = (Inbound.Verified) inbound;
        assertThat(verified.eventId()).isEqualTo("evt_123456");
        assertThat(verified.eventType()).isEqualTo("payment.success");
        assertThat(verified.occurredAt()).isEqualTo(NOW);
        assertThat(verified.status()).isEqualTo(new ChargeStatus.Succeeded(NOW));
    }

    @Test
    void TODO_PAYTEK_webhookWithoutPartnerTransactionIdIsVerifiedButUncorrelated() {
        // O exemplo documentado só traz payment_id: sem a nossa referência não há correlação por webhook.
        Inbound.Verified verified = (Inbound.Verified) receive(ImaliwayFixtures.read("webhook-payment-success.json"), NOW.getEpochSecond());

        assertThat(verified.ref()).isEqualTo(Optional.empty());
    }

    @Test
    void TODO_PAYTEK_webhookCorrelatesByPartnerTransactionIdWhenPresent() {
        Inbound.Verified verified = (Inbound.Verified) receive(
                ImaliwayFixtures.read("webhook-payment-success-with-reference.json"), NOW.getEpochSecond());

        assertThat(verified.ref()).contains(new ChargeRef("MPS25KLHLIKA"));
    }

    @Test
    void theTransactionIdIsUsedOnlyWhenItLooksLikeOurReference() {
        Inbound.Verified ours = (Inbound.Verified) receive(
                "{\"id\":\"e\",\"type\":\"payment.failed\",\"data\":{\"transaction_id\":\"AB12CD34EF56\"}}", NOW.getEpochSecond());
        Inbound.Verified theirs = (Inbound.Verified) receive(
                "{\"id\":\"e\",\"type\":\"payment.failed\",\"data\":{\"transaction_id\":\"pay_123\"}}", NOW.getEpochSecond());

        assertThat(ours.ref()).contains(new ChargeRef("AB12CD34EF56"));
        assertThat(theirs.ref()).isEmpty();
    }

    @Test
    void TODO_PAYTEK_signatureHeaderWithoutSha256Prefix() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        String timestamp = Long.toString(NOW.getEpochSecond());

        Inbound bare = gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1", "X-Webhook-Timestamp", timestamp,
                "X-Webhook-Signature", ImaliwayFixtures.hmac(HMAC_KEY, timestamp, body)));
        Inbound prefixed = receive(body, NOW.getEpochSecond());

        assertThat(bare).isInstanceOf(Inbound.Verified.class);
        assertThat(prefixed).isInstanceOf(Inbound.Verified.class);
    }

    @Test
    void TODO_PAYTEK_timestampIsUnixSeconds() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        String iso = "2026-12-19T10:00:00Z";

        // Um timestamp ISO corretamente assinado é recusado (falha fechada) até a Paytek confirmar o formato.
        Inbound isoSigned = gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1", "X-Webhook-Timestamp", iso,
                "X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, iso, body)));

        assertRejected(isoSigned);
        assertThat(receive(body, NOW.getEpochSecond())).isInstanceOf(Inbound.Verified.class);
    }

    @Test
    void aTamperedBodyIsRejected() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        Map<String, String> headers = ImaliwayFixtures.signedHeaders(HMAC_KEY, "evt-1", NOW.getEpochSecond(), body);

        assertRejected(gateway.receive(bytes(body.replace("SUCCESS", "FAILED")), headers));
        assertRejected(gateway.receive(bytes(body + " "), headers));
    }

    @Test
    void aSignatureOverADifferentTimestampIsRejected() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        long signedAt = NOW.getEpochSecond();

        Inbound inbound = gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1",
                "X-Webhook-Timestamp", Long.toString(signedAt + 1),
                "X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, Long.toString(signedAt), body)));

        assertRejected(inbound);
    }

    @Test
    void aSignatureFromAnotherKeyIsRejected() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        Inbound inbound = gateway.receive(bytes(body), ImaliwayFixtures.signedHeaders("another-key", "evt-1", NOW.getEpochSecond(), body));

        assertRejected(inbound);
    }

    @ParameterizedTest
    @CsvSource(value = {"sha256=deadbeef", "deadbeef", "sha256=", "''", "sha256=0000000000000000000000000000000000000000000000000000000000000000"},
            quoteCharacter = '\'')
    void wrongLengthOrGarbageSignaturesAreRejected(String signature) {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        Inbound inbound = gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1",
                "X-Webhook-Timestamp", Long.toString(NOW.getEpochSecond()), "X-Webhook-Signature", signature));

        assertRejected(inbound);
    }

    @Test
    void missingHeadersAreRejected() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        assertRejected(gateway.receive(bytes(body), Map.of()));
        assertRejected(gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1")));
        assertRejected(gateway.receive(null, Map.of()));
    }

    @Test
    void aTimestampSixMinutesOldOrSixMinutesAheadIsRejectedEvenWhenSignedCorrectly() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        assertRejected(receive(body, NOW.minus(Duration.ofMinutes(6)).getEpochSecond()));
        assertRejected(receive(body, NOW.plus(Duration.ofMinutes(6)).getEpochSecond()));
        assertThat(receive(body, NOW.minus(Duration.ofMinutes(4)).getEpochSecond())).isInstanceOf(Inbound.Verified.class);
        assertThat(receive(body, NOW.plus(Duration.ofMinutes(4)).getEpochSecond())).isInstanceOf(Inbound.Verified.class);
    }

    @Test
    void withoutAConfiguredSecretEverythingIsRejected() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        ImaliwayPaymentGateway noSecret = gatewayWith("");

        assertRejected(noSecret.receive(bytes(body), ImaliwayFixtures.signedHeaders("x", "evt-1", NOW.getEpochSecond(), body)));
        assertRejected(gatewayWith(null).receive(bytes(body), ImaliwayFixtures.signedHeaders("x", "evt-1", NOW.getEpochSecond(), body)));
    }

    @ParameterizedTest
    @CsvSource({"PAYMENT.SUCCESS,payment.success,Succeeded", "payment.success,payment.success,Succeeded",
            "PAYMENT.FAILED,payment.failed,Failed", "Payment.Pending,payment.pending,Pending",
            "payment.expired,payment.expired,Expired"})
    void eventTypesAreReadCaseInsensitivelyAndNormalisedToLowerCase(String type, String normalised, String kind) {
        String body = "{\"id\":\"e\",\"type\":\"" + type + "\",\"data\":{}}";

        Inbound.Verified verified = (Inbound.Verified) receive(body, NOW.getEpochSecond());

        assertThat(verified.eventType()).isEqualTo(normalised);
        assertThat(verified.status().getClass().getSimpleName()).isEqualTo(kind);
    }

    @Test
    void anUnknownEventTypeIsVerifiedButCarriesNoStatusToApply() {
        Inbound.Verified verified = (Inbound.Verified) receive(
                "{\"id\":\"e\",\"type\":\"payment.refunded\",\"data\":{}}", NOW.getEpochSecond());

        assertThat(verified.status()).isInstanceOf(ChargeStatus.Unreachable.class);
    }

    @Test
    void theDataStatusIsOnlyAFallbackWhenTheTypeIsUnknown() {
        Inbound.Verified fallback = (Inbound.Verified) receive(
                "{\"id\":\"e\",\"type\":\"something\",\"data\":{\"status\":\"SUCCESS\"}}", NOW.getEpochSecond());
        Inbound.Verified typeWins = (Inbound.Verified) receive(
                "{\"id\":\"e\",\"type\":\"payment.failed\",\"data\":{\"status\":\"SUCCESS\"}}", NOW.getEpochSecond());

        assertThat(fallback.status()).isEqualTo(new ChargeStatus.Succeeded(NOW));
        assertThat(typeWins.status()).isInstanceOf(ChargeStatus.Failed.class);
    }

    @Test
    void headerNamesAreCaseInsensitive() {
        String body = "{\"type\":\"payment.pending\",\"data\":{}}";
        String timestamp = Long.toString(NOW.getEpochSecond());

        Inbound inbound = gateway.receive(bytes(body), Map.of("x-webhook-id", "evt-9", "x-webhook-timestamp", timestamp,
                "X-WEBHOOK-SIGNATURE", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, timestamp, body)));

        assertThat(inbound).isInstanceOf(Inbound.Verified.class);
        assertThat(((Inbound.Verified) inbound).eventId()).isEqualTo("evt-9");
    }

    @Test
    void theEventIdFallsBackToTheBodyIdAndAMissingIdIsMalformed() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        String timestamp = Long.toString(NOW.getEpochSecond());
        Map<String, String> withoutId = Map.of("X-Webhook-Timestamp", timestamp,
                "X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, timestamp, body));
        String noIdBody = "{\"type\":\"payment.success\",\"data\":{}}";

        Inbound.Verified fallback = (Inbound.Verified) gateway.receive(bytes(body), withoutId);
        Inbound missing = gateway.receive(bytes(noIdBody), Map.of("X-Webhook-Timestamp", timestamp,
                "X-Webhook-Signature", "sha256=" + ImaliwayFixtures.hmac(HMAC_KEY, timestamp, noIdBody)));

        assertThat(fallback.eventId()).isEqualTo("evt_123456");
        assertThat(missing).isInstanceOf(Inbound.Rejected.class);
        assertThat(((Inbound.Rejected) missing).malformed()).isTrue();
    }

    @Test
    void aValidlySignedButUnreadableBodyIsMalformedNotUnauthorised() {
        Inbound inbound = receive("not json at all {{{", NOW.getEpochSecond());

        assertThat(inbound).isInstanceOf(Inbound.Rejected.class);
        assertThat(((Inbound.Rejected) inbound).malformed()).isTrue();
    }

    @Test
    void anInvalidSignatureIsNotMalformedAndTheAllegedEventIdIsTruncated() {
        String longId = "x".repeat(500);
        Inbound inbound = gateway.receive(bytes("{}"), Map.of("X-Webhook-Id", longId,
                "X-Webhook-Timestamp", Long.toString(NOW.getEpochSecond()), "X-Webhook-Signature", "sha256=00"));

        Inbound.Rejected rejected = (Inbound.Rejected) inbound;
        assertThat(rejected.malformed()).isFalse();
        assertThat(rejected.eventIdHint()).hasSize(100);
    }

    @Test
    void theSignedBodyIdWinsOverTheUnsignedHeaderId() {
        String body = "{\"id\":\"body-id\",\"type\":\"payment.pending\",\"data\":{}}";

        Inbound.Verified verified = (Inbound.Verified) receive(body, NOW.getEpochSecond());

        assertThat(verified.eventId()).isEqualTo("body-id");
    }

    @Test
    void TODO_PAYTEK_theHeaderIdIsOnlyAFallbackWhenTheBodyHasNone() {
        String body = "{\"type\":\"payment.pending\",\"data\":{}}";

        Inbound.Verified verified = (Inbound.Verified) receive(body, NOW.getEpochSecond());

        assertThat(verified.eventId()).isEqualTo("evt-1");
    }

    @Test
    void aStatusOnlyInDataStatusIsStoredWithANormalisedEventType() {
        String body = "{\"id\":\"e\",\"data\":{\"status\":\"SUCCESS\"}}";

        Inbound.Verified verified = (Inbound.Verified) receive(body, NOW.getEpochSecond());

        assertThat(verified.eventType()).isEqualTo("payment.success");
    }

    @Test
    void onlyOneOfTheTimestampAndSignatureHeadersIsRejectedNotAnError() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        Map<String, String> full = ImaliwayFixtures.signedHeaders(HMAC_KEY, "evt-1", NOW.getEpochSecond(), body);

        assertRejected(gateway.receive(bytes(body), Map.of("X-Webhook-Timestamp", full.get("X-Webhook-Timestamp"))));
        assertRejected(gateway.receive(bytes(body), Map.of("X-Webhook-Signature", full.get("X-Webhook-Signature"))));
        assertRejected(gateway.receive(bytes(body), Map.of()));
    }

    @Test
    void theSignaturePrefixIsCaseInsensitive() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");
        String ts = Long.toString(NOW.getEpochSecond());

        Inbound inbound = gateway.receive(bytes(body), Map.of("X-Webhook-Id", "evt-1", "X-Webhook-Timestamp", ts,
                "X-Webhook-Signature", "SHA256=" + ImaliwayFixtures.hmac(HMAC_KEY, ts, body)));

        assertThat(inbound).isInstanceOf(Inbound.Verified.class);
    }

    @Test
    void theTimestampToleranceIsInclusiveAtExactlyFiveMinutesInBothDirections() {
        String body = ImaliwayFixtures.read("webhook-payment-success.json");

        assertThat(receive(body, NOW.minusSeconds(300).getEpochSecond())).isInstanceOf(Inbound.Verified.class);
        assertThat(receive(body, NOW.plusSeconds(300).getEpochSecond())).isInstanceOf(Inbound.Verified.class);
        assertRejected(receive(body, NOW.minusSeconds(301).getEpochSecond()));
        assertRejected(receive(body, NOW.plusSeconds(301).getEpochSecond()));
    }

    @Test
    void theEventIdLengthLimitIsExactlyTwoHundredCharacters() {
        String ok = "{\"id\":\"" + "a".repeat(200) + "\",\"type\":\"payment.pending\",\"data\":{}}";
        String tooLong = "{\"id\":\"" + "a".repeat(201) + "\",\"type\":\"payment.pending\",\"data\":{}}";

        assertThat(receive(ok, NOW.getEpochSecond())).isInstanceOf(Inbound.Verified.class);
        assertRejected(receive(tooLong, NOW.getEpochSecond()));
    }
}
