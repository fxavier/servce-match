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
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 0 * * * *", NOW)).isInstanceOf(IllegalStateException.class);
        // 25 min + 5 min de folga = 30 min = CANCEL_MARGIN: já não cabe (estrito).
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 */25 * * * *", NOW)).isInstanceOf(IllegalStateException.class);
    }

    @Test
    void theWorstGapDecidesNotTheNextOne() {
        // Os intervalos são 50 e 10 minutos: a partir de 10:00 o primeiro par é 50, a partir de 10:50 é 10.
        for (int minute : new int[] {0, 20, 51, 55}) {
            ZonedDateTime from = NOW.withMinute(minute);
            assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 0,50 * * * *", from))
                    .as("from minute %s", minute).isInstanceOf(IllegalStateException.class);
            assertThatCode(() -> ReconciliationCadenceCheck.verify("0 */10 * * * *", from)).doesNotThrowAnyException();
        }
    }

    @Test
    void aDisabledOrRareCronIsRejectedWithAClearMessage() {
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("-", NOW))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("must not be disabled");
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("0 0 0 1 1 *", NOW)).isInstanceOf(IllegalStateException.class);
    }

    @Test
    void theLargestPeriodThatStillFitsIsAccepted() {
        assertThatCode(() -> ReconciliationCadenceCheck.verify("0 */24 * * * *", NOW)).doesNotThrowAnyException();
    }

    @Test
    void aPerSecondCronIsAcceptedFromAnyStart() {
        assertThatCode(() -> ReconciliationCadenceCheck.verify("* * * * * *", NOW)).doesNotThrowAnyException();
        assertThatCode(() -> ReconciliationCadenceCheck.verify("* * * * * *", NOW.withHour(23))).doesNotThrowAnyException();
    }

    @Test
    void theVerdictOfADenseThenSparseCronDoesNotDependOnTheStartTime() {
        // 36 000 disparos por dia, depois um intervalo de 14 h: rejeitado de qualquer hora de arranque.
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("* * 0-9 * * *", NOW.withHour(0).withMinute(0)))
                .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("* * 0-9 * * *", NOW.withHour(8)))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void aWeekdaysOnlyCronIsRejectedForItsWeekendGap() {
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("* * * * * MON-FRI", NOW)).isInstanceOf(IllegalStateException.class);
    }
    @Test
    void aSparseWindowAfterADenseOneIsStillCaught() {
        assertThatThrownBy(() -> ReconciliationCadenceCheck.verify("* * 0-3 * * *", NOW)).isInstanceOf(IllegalStateException.class);
    }
}
