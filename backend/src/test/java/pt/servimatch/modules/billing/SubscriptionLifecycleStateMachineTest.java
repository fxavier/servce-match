package pt.servimatch.modules.billing;

import pt.servimatch.testsupport.SubscriptionFixtures;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.events.SubscriptionActivated;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.modules.billing.internal.NonRenewalPeriodEndJob;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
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
 * para exercitar as escritas condicionais em SQL. Todos os estados são
 * alcançados pelo caminho de produção ({@code createPending → confirmPayment →
 * beginCharge → jobs}); a renovação e a graça em profundidade estão em
 * {@link SubscriptionRenewalCycleTest}.
 */
class SubscriptionLifecycleStateMachineTest {

    private static final PayerAccount PAYER = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);

    private final JdbcClient jdbcClient = TestDatabase.jdbcClient();
    private final List<Object> publishedEvents = new ArrayList<>();
    private final JdbcSubscriptionRepository repository = new JdbcSubscriptionRepository(jdbcClient);
    private final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbcClient),
            repository,
            (ApplicationEventPublisher) publishedEvents::add);

    private UUID providerId() {
        return TestDatabase.createProvider(jdbcClient);
    }

    private UUID planId() {
        return TestDatabase.createPlan(jdbcClient, 4500);
    }

    private Subscription pending(UUID provider) {
        return lifecycle.createPending(provider, planId(), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
    }

    /** ACTIVE cujo período terminou há {@code endedAgo}. */
    private Subscription activeEnded(UUID provider, Duration endedAgo) {
        Subscription subscription = pending(provider);
        Instant paidAt = Instant.now().atZone(BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt);
        publishedEvents.clear();
        return lifecycle.findById(subscription.id()).orElseThrow();
    }

    private Subscription cancelledByNonRenewal(UUID provider) {
        Subscription active = activeEnded(provider, Duration.ofHours(1));
        lifecycle.declareNonRenewal(active.id());
        new NonRenewalPeriodEndJob(repository, (ApplicationEventPublisher) publishedEvents::add, Clock.systemUTC()).run();
        Subscription cancelled = lifecycle.findById(active.id()).orElseThrow();
        assertThat(cancelled.status()).isEqualTo(SubscriptionStatus.CANCELLED);
        return cancelled;
    }

    @Test
    void newSubscriptionStartsPending() {
        Subscription subscription = pending(providerId());
        assertThat(subscription.status()).isEqualTo(SubscriptionStatus.PENDING);
    }

    @Test
    void confirmingAPendingSubscriptionMakesItActiveAndPublishesEvent() {
        Subscription subscription = pending(providerId());

        PaymentApplication result = SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, Instant.now());

        assertThat(result).isEqualTo(PaymentApplication.APPLIED);
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(publishedEvents).hasSize(1);
        assertThat(publishedEvents.get(0)).isInstanceOf(SubscriptionActivated.class);
    }

    @Test
    void anEndedPeriodMovesTheActiveSubscriptionToPastDueButKeepsVisibilityInGrace() {
        Subscription active = activeEnded(providerId(), Duration.ofHours(1));

        lifecycle.beginCharge(active.id(), Instant.now());

        Subscription pastDue = lifecycle.findById(active.id()).orElseThrow();
        assertThat(pastDue.status()).isEqualTo(SubscriptionStatus.PAST_DUE);
        assertThat(pastDue.status().grantsVisibility()).isTrue();
    }

    @Test
    void pastDueSubscriptionCanRecoverToActive() {
        Subscription active = activeEnded(providerId(), Duration.ofHours(1));
        Instant previousEnd = active.currentPeriodEnd();
        lifecycle.beginCharge(active.id(), Instant.now());

        PaymentApplication result = SubscriptionFixtures.confirm(lifecycle, active.id(), previousEnd, Instant.now());

        assertThat(result).isEqualTo(PaymentApplication.APPLIED);
        assertThat(lifecycle.findById(active.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);
    }

    @Test
    void terminalStatesNeverTransitionAgain() {
        Subscription cancelled = cancelledByNonRenewal(providerId());

        // Um evento de pagamento tardio (ex.: webhook fora de ordem) nunca ressuscita uma subscrição cancelada.
        PaymentApplication lateEvent = SubscriptionFixtures.confirm(lifecycle, cancelled.id(), cancelled.currentPeriodEnd(), Instant.now());

        assertThat(lateEvent).isEqualTo(PaymentApplication.TERMINAL);
        assertThat(lifecycle.findById(cancelled.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(lifecycle.beginCharge(cancelled.id(), Instant.now())).isEmpty();
    }

    @Test
    void subscribingAgainWhilePendingReusesTheSameSubscription() {
        // O invariante é "no máximo uma subscrição não-terminal por
        // prestador". Antes era imposto deixando o INSERT rebentar, o que
        // dava 500 num duplo clique. Agora reutiliza-se a subscrição pendente
        // — o invariante é o mesmo, a resposta é que deixa de ser um erro.
        UUID provider = providerId();
        UUID plan = planId();
        Subscription first = lifecycle.createPending(provider, plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH);

        Subscription second = lifecycle.createPending(provider, plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH);

        assertThat(second.id()).isEqualTo(first.id());
        assertThat(second.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(countSubscriptions(provider)).isEqualTo(1L);
    }

    @Test
    void subscribingAgainWhileActiveDoesNotTouchThePaidSubscription() {
        UUID provider = providerId();
        Subscription active = pending(provider);
        SubscriptionFixtures.confirm(lifecycle, active.id(), null, Instant.now());

        Subscription returned = lifecycle.createPending(provider, planId(),
                new PayerAccount(Msisdn.parse("+258860000099"), MobileWallet.EMOLA), SubscriptionFixtures.NO_LIVE_PUSH);

        assertThat(returned.id()).isEqualTo(active.id());
        assertThat(returned.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(returned.planId()).as("uma subscrição já paga nunca muda de plano por um checkout").isEqualTo(active.planId());
        assertThat(returned.payer()).isEqualTo(PAYER);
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
        lifecycle.createPending(provider, plan, PAYER, SubscriptionFixtures.NO_LIVE_PUSH);

        assertThatThrownBy(() -> jdbcClient.sql("""
                        INSERT INTO subscription (id, provider_id, plan_id, status, agreed_amount_cents, agreed_currency)
                        VALUES (:id, :providerId, :planId, 'PENDING', 4500, 'MZN')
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
        Subscription subscription = pending(provider);
        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();

        SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, Instant.now());
        assertThat(lifecycle.findById(subscription.id()).orElseThrow().status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(lifecycle.isVisibilityEligible(provider)).isTrue();

        UUID other = providerId();
        Subscription ended = activeEnded(other, Duration.ofHours(1));
        lifecycle.beginCharge(ended.id(), Instant.now());
        assertThat(lifecycle.isVisibilityEligible(other)).isTrue();
    }

    // --- ADR-0011 D5: current_period_end passa a fazer parte do gating de visibilidade ---

    @Test
    void visibilityEligibilityDeniesWhenPeriodEndHasAlreadyPassed() {
        // Status continua ACTIVE mas o período já terminou e nenhum job correu. Sem o requisito
        // de current_period_end, isto seria uma falha aberta (ADR-0011 D5).
        UUID provider = providerId();
        Subscription ended = activeEnded(provider, Duration.ofHours(1));

        assertThat(ended.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();
    }

    @Test
    void firstChargeLeavesPendingAndDeniesVisibility() {
        // ADR-0018 D4: a primeira cobrança deixa a subscrição PENDING (nunca PAST_DUE).
        UUID provider = providerId();
        Subscription subscription = pending(provider);

        Optional<ChargeTicket> ticket = lifecycle.beginCharge(subscription.id(), Instant.now());
        Subscription after = lifecycle.findById(subscription.id()).orElseThrow();

        assertThat(ticket).isPresent();
        assertThat(after.currentPeriodEnd()).isNull();
        assertThat(after.status()).isEqualTo(SubscriptionStatus.PENDING);
        assertThat(lifecycle.isVisibilityEligible(provider)).isFalse();
        assertThat(publishedEvents).isEmpty();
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
        cancelledByNonRenewal(provider);

        Optional<Subscription> mostRecent = lifecycle.findMostRecentByProvider(provider);

        assertThat(mostRecent).isPresent();
        assertThat(mostRecent.get().status()).isEqualTo(SubscriptionStatus.CANCELLED);
        assertThat(lifecycle.findByProvider(provider)).isEmpty();
    }

    @Test
    void mostRecentByProviderReturnsTheLatestRowAcrossMultipleCycles() {
        UUID provider = providerId();
        cancelledByNonRenewal(provider);

        Subscription second = pending(provider);

        Optional<Subscription> mostRecent = lifecycle.findMostRecentByProvider(provider);

        assertThat(mostRecent).isPresent();
        assertThat(mostRecent.get().id()).isEqualTo(second.id());
        assertThat(mostRecent.get().status()).isEqualTo(SubscriptionStatus.PENDING);
    }
}
