package pt.servimatch.modules.billing;

/**
 * Recusa de mudar plano ou pagador de uma subscrição {@code PENDING} enquanto há um push de pagamento
 * vivo: o pagador aprovaria o valor antigo. É a <b>única</b> recusa que o checkout traduz em 409; qualquer
 * outra falha de estado é uma invariante partida.
 */
public class PaymentInProgressException extends RuntimeException {

    public PaymentInProgressException() {
        super("Subscription cannot be repointed while a payment is in progress");
    }
}
