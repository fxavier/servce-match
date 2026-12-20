package pt.servimatch.modules.billing;

import java.util.Optional;

/**
 * Carteira móvel aceite, todas por push USSD ao número pagador (ADR-0018 D5).
 * Sem {@code IMALI}: a conta iMali é um número de 9 dígitos que não tem de ser
 * o MSISDN do pagador, pelo que fica de fora até a Paytek esclarecer (ledger D22).
 */
public enum MobileWallet {
    MPESA, EMOLA, MKESH;

    /**
     * Sugestão pelo prefixo (84/85 → MPESA, 86/87 → EMOLA, 82/83 → MKESH).
     * Portabilidade de número ⇒ é sugestão, nunca imposição: a carteira é
     * escolhida pelo prestador (ADR-0018 D5).
     */
    public static Optional<MobileWallet> suggestedFor(Msisdn msisdn) {
        return switch (msisdn.national().substring(0, 2)) {
            case "84", "85" -> Optional.of(MPESA);
            case "86", "87" -> Optional.of(EMOLA);
            case "82", "83" -> Optional.of(MKESH);
            default -> Optional.empty();
        };
    }
}
