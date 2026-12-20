package pt.servimatch.modules.payments;

import java.util.UUID;

/**
 * O único ponto de cobrança de uma subscrição (ADR-0018 D12): <i>checkout</i>
 * inicial, "pagar agora", renovação ({@code SubscriptionPeriodEndJob}) e
 * reconciliação passam por aqui.
 *
 * <p>Persiste antes de chamar (a referência de 12 caracteres e o pagamento
 * {@code SUBMITTING} estão gravados antes do pedido HTTP), chama o gateway fora
 * de qualquer transação e garante, por índice único parcial, no máximo <b>um
 * push vivo por (subscrição, ciclo)</b>. Cobra sempre o preço acordado (D8).
 * Nunca ativa a subscrição por si: a ativação só vem de um pagamento confirmado.
 */
public interface SubscriptionCharging {

    ChargeOutcome charge(UUID subscriptionId);
}
