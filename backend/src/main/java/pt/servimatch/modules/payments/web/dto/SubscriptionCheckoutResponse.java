package pt.servimatch.modules.payments.web.dto;

import pt.servimatch.modules.billing.PayerAccount;

import java.util.UUID;

/** Espelha {@code SubscriptionCheckout} no contrato: o pagamento confirma-se no telemóvel do pagador. */
public record SubscriptionCheckoutResponse(
        UUID subscriptionId,
        String status,
        String wallet,
        String maskedMsisdn,
        String chargeStatus) {

    public static SubscriptionCheckoutResponse of(UUID subscriptionId, String status, PayerAccount payer, String chargeStatus) {
        return new SubscriptionCheckoutResponse(subscriptionId, status, payer.wallet().name(), payer.msisdn().masked(), chargeStatus);
    }
}
