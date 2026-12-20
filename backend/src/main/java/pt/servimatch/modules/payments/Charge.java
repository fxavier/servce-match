package pt.servimatch.modules.payments;

import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;

import java.time.Instant;
import java.util.Objects;

/**
 * Um pedido de cobrança por push. {@code amountCents} é inteiro e
 * {@code currency} ISO-4217; a conversão para o formato do fornecedor é do
 * adaptador. O pagador é PII: {@link #toString()} mascara-o.
 */
public record Charge(ChargeRef ref, long amountCents, String currency, Msisdn payer, MobileWallet wallet, Instant expiresAt) {

    public Charge {
        Objects.requireNonNull(ref, "ref");
        Objects.requireNonNull(currency, "currency");
        Objects.requireNonNull(payer, "payer");
        Objects.requireNonNull(wallet, "wallet");
        Objects.requireNonNull(expiresAt, "expiresAt");
    }

    @Override
    public String toString() {
        return "Charge[ref=" + ref + ", amountCents=" + amountCents + ", currency=" + currency
                + ", payer=" + payer.masked() + ", wallet=" + wallet + ", expiresAt=" + expiresAt + "]";
    }
}
