package pt.servimatch.modules.payments.web;

import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.ProviderAccountResolver;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionPlan;
import pt.servimatch.modules.payments.SubscriptionCharging;
import pt.servimatch.modules.payments.web.dto.CreateSubscriptionRequest;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/** Só a recusa "pagamento em curso" é 409; qualquer outra {@code IllegalStateException} é invariante partida (500). */
class SubscriptionControllerErrorMappingTest {

    private final SubscriptionLifecycle lifecycle = mock(SubscriptionLifecycle.class);
    private final ProviderAccountResolver resolver = mock(ProviderAccountResolver.class);
    private final SubscriptionCharging charging = mock(SubscriptionCharging.class);
    private final SubscriptionController controller = new SubscriptionController(lifecycle, resolver, charging);
    private final UUID providerId = UUID.randomUUID();
    private final UUID planId = UUID.randomUUID();
    private final Jwt jwt = Jwt.withTokenValue("t").header("alg", "none").subject("sub-1").build();

    SubscriptionControllerErrorMappingTest() {
        when(resolver.resolveProviderId("sub-1")).thenReturn(Optional.of(providerId));
        SubscriptionPlan plan = mock(SubscriptionPlan.class);
        when(plan.id()).thenReturn(planId);
        when(plan.active()).thenReturn(true);
        when(lifecycle.findPlan(planId)).thenReturn(Optional.of(plan));
        when(lifecycle.findByProvider(providerId)).thenReturn(Optional.empty());
    }

    private CreateSubscriptionRequest request() {
        return new CreateSubscriptionRequest(planId, "+258840000012", "MPESA");
    }

    @Test
    void anUnrelatedIllegalStateIsNotSwallowedAsA409() {
        when(lifecycle.createPending(any(), any(), any(PayerAccount.class), any())).thenThrow(new IllegalStateException("invariant broken"));

        assertThatThrownBy(() -> controller.createSubscription(jwt, request())).isInstanceOf(IllegalStateException.class);
    }

    @Test
    void thePaymentInProgressRefusalIsA409() {
        when(lifecycle.createPending(any(), any(), any(PayerAccount.class), any()))
                .thenThrow(new pt.servimatch.modules.billing.PaymentInProgressException());

        assertThat(controller.createSubscription(jwt, request()).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
    }
}
