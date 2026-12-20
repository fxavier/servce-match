package pt.servimatch.modules.payments.web.dto;

import pt.servimatch.modules.billing.PayerAccount;

/** Espelha {@code MaskedPayer}: o número completo nunca sai da API. */
public record MaskedPayerDto(String maskedMsisdn, String wallet) {

    public static MaskedPayerDto from(PayerAccount payer) {
        return new MaskedPayerDto(payer.msisdn().masked(), payer.wallet().name());
    }
}
