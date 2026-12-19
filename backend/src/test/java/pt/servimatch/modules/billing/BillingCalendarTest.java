package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZonedDateTime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class BillingCalendarTest {

    @Test
    void zoneIsMaputoAndGraceIsThreeDays() {
        assertThat(BillingCalendar.ZONE).isEqualTo(ZoneId.of("Africa/Maputo"));
        assertThat(BillingCalendar.GRACE).isEqualTo(Duration.ofDays(3));
    }

    @Test
    void monthlyAdditionClampsToEndOfFebruaryInMaputoTime() {
        Instant jan31 = ZonedDateTime.of(2027, 1, 31, 10, 0, 0, 0, BillingCalendar.ZONE).toInstant();
        Instant end = BillingCalendar.addInterval(jan31, "MONTHLY");
        assertThat(end.atZone(BillingCalendar.ZONE)).isEqualTo(ZonedDateTime.of(2027, 2, 28, 10, 0, 0, 0, BillingCalendar.ZONE));
        Instant leapJan31 = ZonedDateTime.of(2028, 1, 31, 10, 0, 0, 0, BillingCalendar.ZONE).toInstant();
        assertThat(BillingCalendar.addInterval(leapJan31, "MONTHLY").atZone(BillingCalendar.ZONE).getDayOfMonth()).isEqualTo(29);
    }

    @Test
    void monthBoundaryIsDecidedInMaputoNotUtc() {
        // 2027-01-31 23:30 UTC = 2027-02-01 01:30 Maputo (UTC+2): + 1 mês em Maputo = 1 de março.
        Instant from = Instant.parse("2027-01-31T23:30:00Z");
        Instant end = BillingCalendar.addInterval(from, "MONTHLY");
        assertThat(end).isEqualTo(Instant.parse("2027-02-28T23:30:00Z"));
        assertThat(end.atZone(BillingCalendar.ZONE).getMonthValue()).isEqualTo(3);
    }

    @Test
    void unknownIntervalFailsLoudly() {
        assertThatThrownBy(() -> BillingCalendar.addInterval(Instant.now(), "YEARLY"))
                .isInstanceOf(IllegalStateException.class);
    }
}
