package pt.servimatch.modules.payments;

import java.time.Instant;
import java.util.Optional;

/**
 * Estado observado diretamente no gateway (fonte de verdade) para o job de
 * reconciliação.
 *
 * <p>{@code currentPeriodStart}/{@code currentPeriodEnd} são o período
 * <b>corrente do lado do gateway</b>, quando o objeto consultado o conhece
 * (Stripe: a subscrição). Existem porque corrigir uma divergência sem eles
 * seria pior do que não a corrigir: reativar uma subscrição reutilizando o
 * período que <b>nós</b> temos guardado repõe o estado {@code ACTIVE} com um
 * período já expirado — e uma subscrição {@code ACTIVE} com período expirado
 * não concede visibilidade (ver {@code SubscriptionVisibilitySql}) nem volta a
 * ser varrida pelo {@code PastDueSweepJob}, que seleciona por
 * {@code PAST_DUE}. O prestador ficaria num limbo pior do que aquele de onde
 * veio.
 *
 * <p>Vazios quando o gateway não expõe período para o objeto consultado
 * (ex.: uma <i>Checkout Session</i>, ou o modelo <i>invoice-based</i> do
 * Eupago/IfthenPay). Nesse caso a reconciliação não deve inventar um.
 */
public record ReconciledPaymentState(
        Status status,
        Instant occurredAt,
        Optional<Instant> currentPeriodStart,
        Optional<Instant> currentPeriodEnd) {

    public ReconciledPaymentState(Status status, Instant occurredAt) {
        this(status, occurredAt, Optional.empty(), Optional.empty());
    }

    /** Período corrente conhecido e utilizável para uma transição de ativação. */
    public boolean hasPeriod() {
        return currentPeriodStart.isPresent() && currentPeriodEnd.isPresent();
    }

    public enum Status {PAID, FAILED, PENDING, CANCELED, UNKNOWN}
}
