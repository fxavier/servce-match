package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** ADR-0018 D5: E.164 {@code +2588[2-7]XXXXXXX}, validado à entrada, nunca exposto em texto. */
class MsisdnTest {

    @Test
    void acceptsMozambicanMobileNumbersAndStripsSpaces() {
        assertThat(Msisdn.parse("+258820000000").e164()).isEqualTo("+258820000000");
        assertThat(Msisdn.parse("+258 84 000 0012").e164()).isEqualTo("+258840000012");
        assertThat(Msisdn.parse("+258870000099").e164()).isEqualTo("+258870000099");
    }

    @Test
    void rejectsInvalidNumbersWithoutEchoingTheInput() {
        for (String bad : new String[] {"+258810000000", "+25884000001", "840000012", "+258840000012 9", "", "+258 8x 000 0012"}) {
            assertThatThrownBy(() -> Msisdn.parse(bad))
                    .isInstanceOf(IllegalArgumentException.class)
                    .hasMessageNotContaining("8400")
                    .hasMessageNotContaining("81000")
                    .hasMessageNotContaining("840000");
        }
        assertThatThrownBy(() -> Msisdn.parse(null)).isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void nationalFormIsTheNineDigitsAfterTheCountryCode() {
        assertThat(Msisdn.parse("+258840000012").national()).isEqualTo("840000012");
    }

    @Test
    void toStringIsMasked() {
        Msisdn msisdn = Msisdn.parse("+258840000012");
        assertThat(msisdn.masked()).isEqualTo("+258 84 ••• ••12");
        assertThat(msisdn.toString()).isEqualTo(msisdn.masked()).doesNotContainPattern("\\d{9}");
    }

    @Test
    void equalityIsOnE164() {
        assertThat(Msisdn.parse("+258 84 000 0012")).isEqualTo(Msisdn.parse("+258840000012"))
                .hasSameHashCodeAs(Msisdn.parse("+258840000012"));
    }

    @Test
    void walletSuggestionFollowsThePrefixOnly() {
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258840000012"))).contains(MobileWallet.MPESA);
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258850000012"))).contains(MobileWallet.MPESA);
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258860000012"))).contains(MobileWallet.EMOLA);
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258870000012"))).contains(MobileWallet.EMOLA);
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258820000012"))).contains(MobileWallet.MKESH);
        assertThat(MobileWallet.suggestedFor(Msisdn.parse("+258830000012"))).contains(MobileWallet.MKESH);
    }

    @Test
    void onlyThreeWalletsExist() {
        assertThat(MobileWallet.values()).hasSize(3);
    }

    @Test
    void payerAccountToStringIsMasked() {
        PayerAccount payer = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);
        assertThat(payer.toString()).doesNotContainPattern("\\d{9}").contains("MPESA");
    }
}
