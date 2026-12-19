package pt.servimatch.modules.billing;

import java.util.Objects;

/** Quem paga: número + carteira (ADR-0018 D5). {@code toString} usa a forma mascarada. */
public record PayerAccount(Msisdn msisdn, MobileWallet wallet) {

    public PayerAccount {
        Objects.requireNonNull(msisdn, "msisdn");
        Objects.requireNonNull(wallet, "wallet");
    }

    @Override
    public String toString() {
        return "PayerAccount[msisdn=" + msisdn.masked() + ", wallet=" + wallet + "]";
    }
}
