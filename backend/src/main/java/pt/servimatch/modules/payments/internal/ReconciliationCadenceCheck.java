package pt.servimatch.modules.payments.internal;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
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

    /** Janela que cobre qualquer cron semanal (dia da semana incluído). */
    private static final Duration CYCLE = Duration.ofDays(7);

    ReconciliationCadenceCheck(@Value(ReconciliationJob.CRON) String cron) {
        verify(cron, ZonedDateTime.now(BillingCalendar.ZONE));
    }

    /** O pior intervalo da janela de 7 dias (não o próximo) tem de caber na folga; o veredicto não depende de {@code from}. */
    static void verify(String cron, ZonedDateTime from) {
        if (Scheduled.CRON_DISABLED.equals(cron.trim())) {
            throw new IllegalStateException("Payment reconciliation must not be disabled");
        }
        CronExpression expression = CronExpression.parse(cron);
        ZonedDateTime end = from.plus(CYCLE);
        ZonedDateTime previous = expression.next(from);
        Duration worst = null;
        while (previous != null && previous.isBefore(end)) {
            ZonedDateTime next = expression.next(previous);
            if (next == null) {
                break;
            }
            Duration gap = Duration.between(previous, next);
            if (worst == null || gap.compareTo(worst) > 0) {
                worst = gap;
            }
            previous = next;
        }
        if (worst == null) {
            throw new IllegalStateException("Reconciliation cron must fire repeatedly within a week");
        }
        if (worst.plus(DefaultSubscriptionCharging.EXPIRY_SLACK).compareTo(BillingCalendar.CANCEL_MARGIN) >= 0) {
            throw new IllegalStateException("Reconciliation worst-case gap (" + worst + ") plus expiry slack must stay below the "
                    + "grace cancel margin (" + BillingCalendar.CANCEL_MARGIN + ")");
        }
    }
}
