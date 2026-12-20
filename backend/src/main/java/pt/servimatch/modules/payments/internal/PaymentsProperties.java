package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import pt.servimatch.modules.billing.BillingCalendar;

import java.time.Duration;

/**
 * Configuração de {@code payments} independente do fornecedor.
 *
 * <p>{@code pushTtl} é o TTL do push (ADR-0018 D17). O valor por omissão e o
 * <b>teto</b> são {@link BillingCalendar#LATE_PAYMENT_TOLERANCE} (ledger D28):
 * um push enviado na última hora da graça tem de poder ser aprovado e aceite, o
 * que só vale enquanto o TTL não exceder a tolerância. Descer o valor por
 * configuração (se o sandbox recusar 15 minutos) é seguro; subi-lo acima da
 * tolerância não é — é limitado e registado.
 */
public record PaymentsProperties(Duration pushTtl) {

    private static final Logger log = LoggerFactory.getLogger(PaymentsProperties.class);

    public PaymentsProperties {
        if (pushTtl == null || pushTtl.isZero() || pushTtl.isNegative()) {
            throw new IllegalArgumentException("Push TTL must be positive");
        }
    }

    /** {@code configured} nulo → omissão (a tolerância); acima da tolerância → limitado a ela. */
    public static PaymentsProperties of(Duration configured) {
        Duration ceiling = BillingCalendar.LATE_PAYMENT_TOLERANCE;
        if (configured == null) {
            return new PaymentsProperties(ceiling);
        }
        if (configured.compareTo(ceiling) > 0) {
            log.warn("Push TTL above the late-payment tolerance was capped to it (configured={}, cap={})", configured, ceiling);
            return new PaymentsProperties(ceiling);
        }
        return new PaymentsProperties(configured);
    }
}
