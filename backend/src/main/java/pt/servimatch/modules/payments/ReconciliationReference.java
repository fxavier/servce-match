package pt.servimatch.modules.payments;

import java.util.Optional;

/**
 * O que a reconciliação sabe sobre uma subscrição, para que o <b>adaptador</b>
 * escolha o que consultar no gateway.
 *
 * <p>Antes, {@code reconcile} recebia uma única <i>string</i> opaca e o
 * adaptador adivinhava o seu tipo pelo prefixo ({@code startsWith("sub_")}).
 * Isso obrigava o chamador a conhecer convenções de identificadores da Stripe
 * para escolher qual passar — exatamente o acoplamento que a <i>port</i>
 * existe para evitar — e o chamador escolhia mal: passava o último
 * {@code gatewayPaymentId}, que após o primeiro ciclo é o id da
 * <i>Checkout Session</i>. Uma sessão concluída lê-se {@code paid} para
 * sempre, por ser um objeto histórico congelado e não o estado corrente da
 * subscrição. Consequência: uma subscrição em {@code PAST_DUE} era reposta em
 * {@code ACTIVE} a cada passagem e o varrimento de tolerância — que seleciona
 * por {@code PAST_DUE} — nunca mais a via. Um cartão morto nunca chegava a
 * {@code CANCELLED}.
 *
 * <p>Agora vão ambos os identificadores e cada adaptador usa o que sabe
 * consultar: a Stripe prefere a subscrição; Eupago/IfthenPay, que não têm
 * objeto de subscrição (ADR-0007, modelo <i>invoice-based</i>), usam a
 * referência de pagamento.
 */
public record ReconciliationReference(
        Optional<String> gatewaySubscriptionId,
        Optional<String> latestGatewayPaymentId) {

    public static ReconciliationReference of(String gatewaySubscriptionId, String latestGatewayPaymentId) {
        return new ReconciliationReference(
                blankToEmpty(gatewaySubscriptionId),
                blankToEmpty(latestGatewayPaymentId));
    }

    /** Nada por onde consultar o gateway — o chamador deve abster-se em vez de inventar uma referência. */
    public boolean isEmpty() {
        return gatewaySubscriptionId.isEmpty() && latestGatewayPaymentId.isEmpty();
    }

    private static Optional<String> blankToEmpty(String value) {
        return value == null || value.isBlank() ? Optional.empty() : Optional.of(value);
    }
}
