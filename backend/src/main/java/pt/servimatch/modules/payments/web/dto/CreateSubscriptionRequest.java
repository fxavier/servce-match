package pt.servimatch.modules.payments.web.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.UUID;

/**
 * Espelha {@code CreateSubscription} no contrato. O número e a carteira chegam
 * como texto e são interpretados no controlador (um valor inválido dá {@code 400}
 * sem repetir o número na resposta — o número pagador é PII, ADR-0018 D5).
 */
public record CreateSubscriptionRequest(
        @NotNull UUID planId,
        @NotBlank String payerMsisdn,
        @NotBlank String wallet) {

    @Override
    public String toString() {
        return "CreateSubscriptionRequest[planId=" + planId + ", wallet=" + wallet + "]";
    }
}
