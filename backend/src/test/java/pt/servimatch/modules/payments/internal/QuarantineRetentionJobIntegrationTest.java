package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.sql.Timestamp;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Retenção dos webhooks em quarentena (M2/A8). Só se apagam linhas de assinatura inválida; um evento verificado
 * guarda a idempotência ({@code raw_event_id}) e nunca é tocado.
 */
class QuarantineRetentionJobIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();
    private final Duration retention = Duration.ofDays(30);
    private final QuarantineRetentionJob job = new QuarantineRetentionJob(h.eventRepository, h.clock, retention);

    @AfterEach
    void close() {
        h.close();
    }

    private UUID quarantined(String marker, Duration age) {
        UUID id = h.eventRepository.insertQuarantined("imaliway", marker, null, "{\"sha256\":\"x\",\"size\":1}");
        age(id, age);
        return id;
    }

    private void age(UUID id, Duration age) {
        h.jdbc.sql("UPDATE payment_gateway_event SET received_at = :at WHERE id = :id")
                .param("at", Timestamp.from(h.clock.instant().minus(age))).param("id", id).update();
    }

    private boolean exists(UUID id) {
        return h.eventRepository.findById(id).isPresent();
    }

    @Test
    void deletesQuarantinedEventsOlderThanTheRetentionAndKeepsTheRecentOnes() {
        UUID old = quarantined("evt-" + UUID.randomUUID(), retention.plusHours(1));
        UUID recent = quarantined("evt-" + UUID.randomUUID(), retention.minusHours(1));

        job.purge();

        assertThat(exists(old)).isFalse();
        assertThat(exists(recent)).isTrue();
    }

    @Test
    void neverDeletesAVerifiedEventNoMatterHowOldBecauseItsRawEventIdStillGuardsIdempotency() {
        String rawEventId = "evt-" + UUID.randomUUID();
        UUID verified = h.eventRepository.insertVerified("imaliway", rawEventId, "payment.success", "{}", null).orElseThrow();
        h.eventRepository.markProcessed(verified);
        age(verified, Duration.ofDays(400));

        job.purge();

        assertThat(exists(verified)).isTrue();
        assertThat(h.eventRepository.insertVerified("imaliway", rawEventId, "payment.success", "{}", null))
                .as("a redelivery is still a duplicate").isEmpty();
    }

    @Test
    void aVerifiedEventWhoseRawEventIdLooksLikeQuarantineIsNeverDeleted() {
        String rawEventId = "quarantine:" + UUID.randomUUID();
        UUID verified = h.eventRepository.insertVerified("imaliway", rawEventId, "payment.success", "{}", null).orElseThrow();
        age(verified, Duration.ofDays(400));

        job.purge();

        assertThat(exists(verified)).isTrue();
    }

    @Test
    void purgesInBatchesUntilNothingOldIsLeft() {
        java.util.List<UUID> old = new java.util.ArrayList<>();
        for (int i = 0; i < 5; i++) {
            old.add(quarantined("evt-" + UUID.randomUUID(), retention.plusDays(1)));
        }
        UUID recent = quarantined("evt-" + UUID.randomUUID(), Duration.ofDays(1));

        int deleted = h.eventRepository.deleteQuarantinedBefore(h.clock.instant().minus(retention), 2);

        assertThat(deleted).isGreaterThanOrEqualTo(5);
        assertThat(old).noneMatch(this::exists);
        assertThat(exists(recent)).isTrue();
    }

    @Test
    void purgingTwiceIsANoOp() {
        quarantined("evt-" + UUID.randomUUID(), retention.plusDays(1));
        job.purge();

        assertThat(job.purge()).isZero();
    }

    @Test
    void aRetentionBelowOneDayIsRefused() {
        assertThatThrownBy(() -> new QuarantineRetentionJob(h.eventRepository, h.clock, Duration.ofHours(12)))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
