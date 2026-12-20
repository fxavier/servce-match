package pt.servimatch.modules.billing;

import java.util.regex.Pattern;

/**
 * Número de telemóvel moçambicano em E.164 ({@code +2588[2-7]XXXXXXX},
 * ADR-0018 D5). É PII: nunca vai a log, nunca em eventos, e {@link #toString()}
 * devolve a forma mascarada. A mensagem de erro de {@link #parse} nunca
 * contém o valor recebido.
 */
public final class Msisdn {

    private static final Pattern E164 = Pattern.compile("^\\+2588[2-7][0-9]{7}$");
    private static final String COUNTRY_CODE = "+258";

    private final String e164;

    private Msisdn(String e164) {
        this.e164 = e164;
    }

    /** Aceita {@code +2588[2-7]XXXXXXX}, ignorando espaços; a forma nacional de 9 dígitos é só de saída. */
    public static Msisdn parse(String raw) {
        String compact = raw == null ? "" : raw.replace(" ", "");
        if (!E164.matcher(compact).matches()) {
            throw new IllegalArgumentException("Invalid mobile number: expected E.164 +2588[2-7]XXXXXXX");
        }
        return new Msisdn(compact);
    }

    public String e164() {
        return e164;
    }

    /** Os 9 dígitos a seguir a {@code +258} — formato {@code client_account_number} do iMaliWay. */
    public String national() {
        return e164.substring(COUNTRY_CODE.length());
    }

    /** {@code +258 84 ••• ••12}. */
    public String masked() {
        String national = national();
        return COUNTRY_CODE + " " + national.substring(0, 2) + " ••• ••" + national.substring(national.length() - 2);
    }

    @Override
    public String toString() {
        return masked();
    }

    @Override
    public boolean equals(Object other) {
        return other instanceof Msisdn that && e164.equals(that.e164);
    }

    @Override
    public int hashCode() {
        return e164.hashCode();
    }
}
