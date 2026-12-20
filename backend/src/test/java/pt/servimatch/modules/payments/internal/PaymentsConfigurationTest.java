package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;
import pt.servimatch.modules.payments.internal.imaliway.ImaliwayProperties;
import pt.servimatch.modules.payments.web.dto.CreateSubscriptionRequest;
import pt.servimatch.modules.payments.web.dto.PayerAccountRequest;

import java.time.Duration;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class PaymentsConfigurationTest {

    private final PaymentsConfiguration configuration = new PaymentsConfiguration();

    private ImaliwayProperties properties(String baseUrl, Duration tolerance, String... profiles) {
        MockEnvironment environment = new MockEnvironment();
        environment.setActiveProfiles(profiles);
        return configuration.imaliwayProperties(baseUrl, "", "", "", "", "", tolerance, Duration.ofSeconds(10), environment);
    }

    @Test
    void anHttpBaseUrlIsRefusedOutsideLocalDevAndTest() {
        assertThatThrownBy(() -> properties("http://gateway.example.test/api", null, "prod"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("https");
        assertThatThrownBy(() -> properties("http://gateway.example.test/api", null))
                .isInstanceOf(IllegalStateException.class);
        for (String profile : new String[] {"local", "dev", "test"}) {
            assertThatCode(() -> properties("http://localhost:1/api", null, profile)).doesNotThrowAnyException();
        }
        assertThatCode(() -> properties("https://gateway.example.test/api", null, "prod")).doesNotThrowAnyException();
    }

    @Test
    void theWebhookToleranceIsCappedAtTenMinutesAndFailsFast() {
        assertThatCode(() -> properties("https://x.example.test", Duration.ofMinutes(10), "prod")).doesNotThrowAnyException();
        assertThatThrownBy(() -> properties("https://x.example.test", Duration.ofMinutes(10).plusSeconds(1), "prod"))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> properties("https://x.example.test", Duration.ZERO, "prod"))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void requestDtosNeverPrintThePayerNumber() {
        String number = "+258840000012";
        assertThat(new CreateSubscriptionRequest(UUID.randomUUID(), number, "MPESA").toString()).doesNotContain("840000012");
        assertThat(new PayerAccountRequest(number, "MPESA").toString()).doesNotContain("840000012");
    }
}
