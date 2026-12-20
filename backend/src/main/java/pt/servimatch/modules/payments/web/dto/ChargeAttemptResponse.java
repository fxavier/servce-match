package pt.servimatch.modules.payments.web.dto;

import pt.servimatch.modules.billing.PayerAccount;

/** Espelha {@code ChargeAttempt} ({@code POST /v1/subscriptions/me/payments}). */
public record ChargeAttemptResponse(String chargeStatus, String wallet, String maskedMsisdn) {

    public static ChargeAttemptResponse of(String chargeStatus, PayerAccount payer) {
        return new ChargeAttemptResponse(chargeStatus, payer.wallet().name(), payer.msisdn().masked());
    }
}
