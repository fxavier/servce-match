package pt.servimatch.modules.payments.web.dto;

import jakarta.validation.constraints.NotBlank;

/** Espelha {@code PayerAccount} no contrato ({@code PUT /v1/subscriptions/me/payer}). O número é PII: fora do {@code toString}. */
public record PayerAccountRequest(@NotBlank String payerMsisdn, @NotBlank String wallet) {

    @Override
    public String toString() {
        return "PayerAccountRequest[wallet=" + wallet + "]";
    }
}
