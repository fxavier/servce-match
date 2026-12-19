package pt.servimatch.modules.billing;

import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;

/**
 * Único sítio onde vivem o fuso de faturação e a duração da graça. Os limites
 * de período calculam-se no fuso de Maputo e guardam-se em UTC
 * (ADR-0017 D10).
 */
public final class BillingCalendar {

    public static final ZoneId ZONE = ZoneId.of("Africa/Maputo");

    /** Período de graça depois do fim do período anterior (ADR-0018 D4). */
    public static final Duration GRACE = Duration.ofDays(3);

    private BillingCalendar() {
    }

    public static Instant addInterval(Instant from, String billingInterval) {
        if ("MONTHLY".equals(billingInterval)) {
            return from.atZone(ZONE).plusMonths(1).toInstant();
        }
        throw new IllegalStateException("Unsupported billing interval: " + billingInterval);
    }
}
