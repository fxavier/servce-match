package pt.servimatch.modules.billing;

import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Ciclo de vida da subscrição (ARQUITETURA §12.1) contra Postgres real
 * ({@link TestDatabase}) — sem contentor Spring: {@link DefaultSubscriptionLifecycle}
 * é construído diretamente com um {@link JdbcClient} real, o que já basta
 * para exercitar as escritas condicionais em SQL.
 */
class SubscriptionLifecycleStateMachineTest {

    private final JdbcClient jdbcClient = TestDatabase.jdbcClient();
    private final List<Object> publishedEvents = new ArrayList<>();
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbcClient),
            new JdbcSubscriptionRepository(jdbcClient),
            (ApplicationEventPublisher) publishedEvents::add);

    private UUID providerId() {
        return TestDatabase.createProvider(jdbcClient);
    }

    private UUID planId() {
        return TestDatabase.createPlan(jdbcClient, 4500);
    }

    @Test
    void newSubscriptionStartsPending() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        assertThat(subscription.status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void activatingAPendingSubscriptionMakesItActiveAndPublishesEvent() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        Instant start = Instant.now();
        Instant end = start.plusSeconds(30L * 24 * 3600);

        Subscription activated = lifecycle.activate(subscription.id(), start, end, Instant.now());

        assertThat(activated.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(publishedEvents).hasSize(1);
        assertThat(publishedEvents.get(0)).isInstanceOf(pt.servimatch.modules.billing.events.SubscriptionActivated.class);
    }

    @Test
    void failedPaymentMovesActiveSubscriptionToPastDue() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());

        Subscription pastDue = lifecycle.markPastDue(subscription.id(), Instant.now());

        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.status().grantsVisibility()).isTrue();
    }

    @Test
    void pastDueSubscriptionCanRecoverToActive() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());
        lifecycle.markPastDue(subscription.id(), Instant.now());

        Subscription recovered = lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(2000), Instant.now());

        assertThat(recovered.status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void terminalStatesNeverTransitionAgain_cancelled() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());
        Subscription cancelled = lifecycle.cancel(subscription.id(), Instant.now());
        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);

        // Um evento de pagamento tardio (ex.: webhook fora de ordem) nunca ressuscita uma subscrição cancelada.
        Subscription afterLateEvent = lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(2000), Instant.now());

        assertThat(afterLateEvent.status()).isEqualTo(SubscriptionStatus.CANCELLED);
    }

    @Test
    void terminalStatesNeverTransitionAgain_expired() {
        Subscription subscription = lifecycle.createPending(providerId(), planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());
        Subscription expired = lifecycle.expire(subscription.id(), Instant.now());
        assertThat(expired.status()).isEqualTo(SubscriptionStatus.EXPIRED);

        Subscription afterLateEvent = lifecycle.markPastDue(subscription.id(), Instant.now());

        assertThat(afterLateEvent.status()).isEqualTo(SubscriptionStatus.EXPIRED);
    }

    @Test
    void subscribingAgainWhilePendingReusesTheSameSubscription() {
        // O invariante é "no máximo uma subscrição não-terminal por
        // prestador". Antes era imposto deixando o INSERT rebentar, o que
        // dava 500 num duplo clique. Agora reutiliza-se a subscrição pendente
        // — o invariante é o mesmo, a resposta é que deixa de ser um erro.
        UUID provider = providerId();
        UUID plan = planId();
        Subscription first = lifecycle.createPending(provider, plan, "stripe");

        Subscription second = lifecycle.createPending(provider, plan, "eupago");

        assertThat(second.id()).isEqualTo(first.id());
        assertThat(second.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(second.gateway())
                .as("uma subscrição ainda por pagar segue o último gateway escolhido")
                .isEqualTo("eupago");
        assertThat(countSubscriptions(provider)).isEqualTo(1L);
    }

    @Test
    void subscribingAgainWhileActiveDoesNotTouchThePaidSubscription() {
        UUID provider = providerId();
        UUID plan = planId();
        Subscription active = lifecycle.createPending(provider, plan, "stripe");
        lifecycle.activate(active.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());

        Subscription returned = lifecycle.createPending(provider, planId(), "eupago");

        assertThat(returned.id()).isEqualTo(active.id());
        assertThat(returned.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(returned.gateway())
                .as("uma subscrição já paga nunca muda de gateway por um pedido de checkout")
                .isEqualTo("stripe");
        assertThat(countSubscriptions(provider)).isEqualTo(1L);
    }

    @Test
    void theSchemaStillRefusesASecondNonTerminalSubscription() {
        // A garantia continua a ser do schema, não deste serviço: sob
        // concorrência, dois pedidos podem passar ambos a verificação em
        // memória e é o índice único parcial que arbitra. Escreve-se aqui em
        // SQL direto por ser a única forma de contornar o serviço e provar
        // que a restrição existe — a transição normal está coberta pelos dois
        // testes acima (ADR-0011 D9).
        UUID provider = providerId();
        UUID plan = planId();
        lifecycle.createPending(provider, plan, "stripe");

        assertThatThrownBy(() -> jdbcClient.sql("""
                        INSERT INTO subscription (id, provider_id, plan_id, status, gateway)
                        VALUES (:id, :providerId, :planId, 'PENDING', 'eupago')
                        """)
                .param("id", UUID.randomUUID())
                .param("providerId", provider)
                .param("planId", plan)
                .update())
                .isInstanceOf(DataIntegrityViolationException.class);
    }

    private long countSubscriptions(UUID providerId) {
        return jdbcClient.sql("SELECT count(*) FROM subscription WHERE provider_id = :p")
                .param("p", providerId)
                .query(Long.class)
                .single();
    }

    @Test
    void gatingReflectsCurrentStatus() {
        UUID provider = providerId();
        Subscription subscription = lifecycle.createPending(provider, planId(), "stripe");
        assertThat(lifecycle.hasActiveSubscription(provider)).isFalse();
        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();

        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(1000), Instant.now());
        assertThat(lifecycle.hasActiveSubscription(provider)).isTrue();
        assertThat(lifecycle.isVisibilityEligible(provider)).isTrue();

        lifecycle.markPastDue(subscription.id(), Instant.now());
        assertThat(lifecycle.hasActiveSubscription(provider)).isFalse();
        assertThat(lifecycle.isVisibilityEligible(provider)).isTrue();
    }

    // --- ADR-0011 D5: current_period_end passa a fazer parte do gating de visibilidade ---

    @Test
    void visibilityEligibilityDeniesWhenPeriodEndHasAlreadyPassed() {
        // Simula o job de expiração (SubscriptionPeriodEndJob) ainda não ter corrido:
        // status continua ACTIVE mas o período já terminou. Sem o requisito de
        // current_period_end, isto seria uma falha aberta (ADR-0011 D5).
        UUID provider = providerId();
        Subscription subscription = lifecycle.createPending(provider, planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now().minusSeconds(4000), Instant.now().minusSeconds(1), Instant.now());

        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();
    }

    @Test
    void visibilityEligibilityDeniesPastDueThatNeverHadAPeriod() {
        // PENDING cujo primeiro pagamento falha vai a PAST_DUE sem nunca ter tido
        // current_period_end (NULL). NULL >= tolerância dá "desconhecido" em SQL,
        // que nega — deliberado, não se "corrige" com COALESCE (ADR-0011 D5).
        UUID provider = providerId();
        Subscription subscription = lifecycle.createPending(provider, planId(), "stripe");

        Subscription pastDue = lifecycle.markPastDue(subscription.id(), Instant.now());

        assertThat(pastDue.currentPeriodEnd()).isNull();
        assertThat(pastDue.status().grantsVisibility()).isTrue();
        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();
    }

    // --- GET /v1/subscriptions/me: findMostRecentByProvider ---

    @Test
    void mostRecentByProviderIsEmptyWhenProviderNeverSubscribed() {
        UUID provider = providerId();
        assertThat(lifecycle.findMostRecentByProvider(provider)).isEmpty();
    }

    @Test
    void mostRecentByProviderReturnsTheOnlyTerminalRecordInsteadOfEmpty() {
        // Contrato de GET /v1/subscriptions/me: 404 só quando o prestador NUNCA
        // subscreveu — não quando o histórico é só terminal. findMostRecentByProvider
        // não filtra por estado; é essa a diferença face a findByProvider (não-terminal).
        UUID provider = providerId();
        Subscription subscription = lifecycle.createPending(provider, planId(), "stripe");
        lifecycle.activate(subscription.id(), Instant.now(), Instant.now().plusSeconds(10), Instant.now());
        lifecycle.expire(subscription.id(), Instant.now());

        Optional<Subscription> mostRecent = lifecycle.findMostRecentByProvider(provider);

        assertThat(mostRecent).isPresent();
        assertThat(mostRecent.get().status()).isEqualTo(SubscriptionStatus.EXPIRED);
        assertThat(lifecycle.findByProvider(provider)).isEmpty();
    }

    @Test
    void mostRecentByProviderReturnsTheLatestRowAcrossMultipleCycles() {
        UUID provider = providerId();
        Subscription first = lifecycle.createPending(provider, planId(), "stripe");
        lifecycle.cancel(first.id(), Instant.now());

        Subscription second = lifecycle.createPending(provider, planId(), "eupago");

        Optional<Subscription> mostRecent = lifecycle.findMostRecentByProvider(provider);

        assertThat(mostRecent).isPresent();
        assertThat(mostRecent.get().id()).isEqualTo(second.id());
        assertThat(mostRecent.get().status()).isEqualTo(SubscriptionStatus.PENDING);
    }
}
