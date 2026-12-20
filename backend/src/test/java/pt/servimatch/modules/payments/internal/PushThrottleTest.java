package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class PushThrottleTest {

    private static final Instant NOW = Instant.parse("2026-12-19T10:00:00Z");

    private static JdbcPaymentRepository.PushAttempt attempt(Duration ago, String status) {
        return new JdbcPaymentRepository.PushAttempt(NOW.minus(ago), status);
    }

    @Test
    void noRecentPushesMeansNoWait() {
        assertThat(PushThrottle.retryAfter(List.of(), NOW)).isEmpty();
        assertThat(PushThrottle.retryAfter(List.of(attempt(Duration.ofHours(2), "EXPIRED")), NOW)).isEmpty();
    }

    @Test
    void thirdPushInAnHourIsAllowedAndTheFourthWaitsForTheOldestToLeaveTheWindow() {
        List<JdbcPaymentRepository.PushAttempt> two = List.of(attempt(Duration.ofMinutes(5), "EXPIRED"), attempt(Duration.ofMinutes(20), "EXPIRED"));
        assertThat(PushThrottle.retryAfter(two, NOW)).isEmpty();

        List<JdbcPaymentRepository.PushAttempt> three = List.of(attempt(Duration.ofMinutes(5), "EXPIRED"),
                attempt(Duration.ofMinutes(20), "EXPIRED"), attempt(Duration.ofMinutes(50), "EXPIRED"));
        assertThat(PushThrottle.retryAfter(three, NOW)).contains(Duration.ofMinutes(10));
    }

    @Test
    void theSixthPushInADayIsRefusedUntilTheOldestLeavesTheDay() {
        List<JdbcPaymentRepository.PushAttempt> six = List.of(
                attempt(Duration.ofHours(2), "EXPIRED"), attempt(Duration.ofHours(4), "EXPIRED"), attempt(Duration.ofHours(6), "EXPIRED"),
                attempt(Duration.ofHours(8), "EXPIRED"), attempt(Duration.ofHours(10), "EXPIRED"), attempt(Duration.ofHours(23), "EXPIRED"));
        assertThat(PushThrottle.retryAfter(six, NOW)).contains(Duration.ofHours(1));
    }

    @Test
    void aFailedPushImposesACooldownFromItsOwnCreationTime() {
        assertThat(PushThrottle.retryAfter(List.of(attempt(Duration.ofMinutes(4), "FAILED")), NOW)).contains(Duration.ofMinutes(6));
        assertThat(PushThrottle.retryAfter(List.of(attempt(Duration.ofMinutes(10), "FAILED")), NOW)).isEmpty();
        assertThat(PushThrottle.retryAfter(List.of(attempt(Duration.ofMinutes(11), "FAILED")), NOW)).isEmpty();
    }

    @Test
    void theLimitsAreTheDocumentedOnes() {
        assertThat(PushThrottle.PER_HOUR).isEqualTo(3);
        assertThat(PushThrottle.PER_DAY).isEqualTo(6);
        assertThat(PushThrottle.AFTER_FAILURE).isEqualTo(Duration.ofMinutes(10));
    }
}
