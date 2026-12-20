package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.Test;

import java.time.ZoneOffset;
import java.time.ZonedDateTime;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ReconciliationCadenceCheckTest {

    private static final ZonedDateTime NOW = ZonedDateTime.of(2026, 12, 19, 10, 0, 0, 0, ZoneOffset.UTC);

    @Test
    void theDefaultCadenceFitsInsideTheCancelMargin() {
        assertThatCode(() -> ReconciliationCadenceCheck.verify("0 */10 * * * *", NOW)).doesNotThrowAnyException();
    }

    @Test
    void aCadenceTooSlowForTheCancelMarginFailsFast() {
        // 25 min + 5 min de folga = 30 min = CANCEL_MARGIN: já não cabe (estrito).
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 0 * * * *", NOW))
                .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 */25 * * * *", NOW))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void theLargestPeriodThatStillFitsIsAccepted() {
        assertThatCode(() -> ReconciliationCadenceCheck.verify("0 */24 * * * *", NOW)).doesNotThrowAnyException();
    }
}
