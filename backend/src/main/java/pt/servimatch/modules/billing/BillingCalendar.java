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

    /**
     * Tolerância de pagamento tardio (ledger D28): um pagamento de renovação é
     * aceite até {@code grace_ends_at + tolerância}, e o {@code GraceExpiryJob}
     * só cancela depois disso. Igual ao TTL do push (ADR-0018 D17): um push
     * enviado ainda dentro da graça pode sempre concluir. É a <b>única</b>
     * constante — {@code payments} deriva o TTL do push daqui, nunca de um
     * segundo literal. A visibilidade continua a terminar em
     * {@code grace_ends_at} (D13).
     */
    public static final Duration LATE_PAYMENT_TOLERANCE = Duration.ofMinutes(15);

    /**
     * Folga extra (ledger D30) antes de o {@code GraceExpiryJob} cancelar: o job só
     * cancela depois de {@code grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN},
     * para a reconciliação (mesmo ciclo de 10 min, ordem indefinida) recuperar um
     * webhook perdido de um push ainda válido <b>antes</b> de o estado ser terminal.
     * Não altera a janela de aceitação do pagamento nem a visibilidade (D13).
     * Única constante.
     */
    public static final Duration CANCEL_MARGIN = Duration.ofMinutes(30);

    /**
     * Teto absoluto da retenção do cancelamento (ADR-0018 D34), contado a partir de
     * {@code grace_ends_at + LATE_PAYMENT_TOLERANCE}: passado o teto, o {@code GraceExpiryJob} cancela mesmo
     * com cobrança por resolver. Tem de ser maior que {@code STUCK_AFTER_EXPIRY + EXPIRY_SLACK} (payments).
     * Única constante.
     */
    public static final Duration CANCEL_HOLD_LIMIT = Duration.ofHours(24);

    private BillingCalendar() {
    }

    public static Instant addInterval(Instant from, String billingInterval) {
        if ("MONTHLY".equals(billingInterval)) {
            return from.atZone(ZONE).plusMonths(1).toInstant();
        }
        throw new IllegalStateException("Unsupported billing interval: " + billingInterval);
    }
}
