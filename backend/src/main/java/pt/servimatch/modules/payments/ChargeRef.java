package pt.servimatch.modules.payments;

import java.security.SecureRandom;
import java.util.Objects;
import java.util.regex.Pattern;

/**
 * Referência nossa de uma cobrança: exatamente 12 alfanuméricos maiúsculos
 * (o {@code partner_transaction_id} do iMaliWay, gravado em
 * {@code payment.transaction_id} <b>antes</b> do pedido — ADR-0018 D12).
 */
public record ChargeRef(String value) {

    private static final Pattern FORMAT = Pattern.compile("^[A-Z0-9]{12}$");
    private static final char[] ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".toCharArray();

    public ChargeRef {
        Objects.requireNonNull(value, "value");
        if (!FORMAT.matcher(value).matches()) {
            throw new IllegalArgumentException("Charge reference must be 12 uppercase alphanumerics");
        }
    }

    public static ChargeRef random(SecureRandom random) {
        char[] chars = new char[12];
        for (int i = 0; i < chars.length; i++) {
            chars[i] = ALPHABET[random.nextInt(ALPHABET.length)];
        }
        return new ChargeRef(new String(chars));
    }

    public static boolean isValid(String candidate) {
        return candidate != null && FORMAT.matcher(candidate).matches();
    }

    @Override
    public String toString() {
        return value;
    }
}
