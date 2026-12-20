package pt.servimatch.modules.payments.internal;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.support.CronExpression;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.billing.BillingCalendar;

import java.time.Duration;
import java.time.ZonedDateTime;

/**
 * Falha o arranque se a cadência da reconciliação não cabe na folga de
 * cancelamento (D30): o {@code GraceExpiryJob} só cancela depois de
 * {@code CANCEL_MARGIN}, e a reconciliação tem de correr (e assentar pushes
 * expirados, após {@code EXPIRY_SLACK}) antes disso. O cron é sobreponível por
 * ambiente, daí a verificação.
 */
@Component
class ReconciliationCadenceCheck {

    ReconciliationCadenceCheck(@Value("${SERVIMATCH_PAYMENTS_RECONCILIATION_CRON:0 */10 * * * *}") String cron) {
        verify(cron, ZonedDateTime.now(BillingCalendar.ZONE));
    }

    static void verify(String cron, ZonedDateTime from) {
        CronExpression expression = CronExpression.parse(cron);
        ZonedDateTime first = expression.next(from);
        ZonedDateTime second = first == null ? null : expression.next(first);
        if (second == null) {
            throw new IllegalStateException("Reconciliation cron has no two consecutive fire times");
        }
        Duration period = Duration.between(first, second);
        if (period.plus(DefaultSubscriptionCharging.EXPIRY_SLACK).compareTo(BillingCalendar.CANCEL_MARGIN) >= 0) {
            throw new IllegalStateException("Reconciliation period (" + period + ") plus expiry slack must stay below the "
                    + "grace cancel margin (" + BillingCalendar.CANCEL_MARGIN + ")");
        }
    }
}
