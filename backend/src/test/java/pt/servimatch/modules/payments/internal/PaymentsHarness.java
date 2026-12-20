package pt.servimatch.modules.payments.internal;

import pt.servimatch.testsupport.SubscriptionFixtures;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.PaymentApplication;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.internal.DefaultSubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionPlanRepository;
import pt.servimatch.modules.billing.internal.JdbcSubscriptionRepository;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.testsupport.TestDatabase;

import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Monta o módulo {@code payments} sobre Postgres real e {@link FakePaymentGateway},
 * sem contentor Spring, com um relógio controlável. Todo o estado é levado por
 * caminhos de produção ({@code createPending → charge → webhook/reconciliação});
 * a única escrita direta é a de tempo (idade de linhas) e a de {@code subscription_plan},
 * cujo escritor de produção é o plano 004c.
 */
final class PaymentsHarness implements AutoCloseable {

    static final PayerAccount PAYER = new PayerAccount(Msisdn.parse("+258840000012"), MobileWallet.MPESA);

    final MutableClock clock = new MutableClock();
    final HikariDataSource dataSource = pool();
    final JdbcClient jdbc = JdbcClient.create(dataSource);
    final List<Object> events = new CopyOnWriteArrayList<>();
    final JdbcSubscriptionRepository subscriptionRepository = new JdbcSubscriptionRepository(jdbc);
    final DefaultSubscriptionLifecycle lifecycle = new DefaultSubscriptionLifecycle(
            new JdbcSubscriptionPlanRepository(jdbc), subscriptionRepository, (ApplicationEventPublisher) events::add, clock);
    final JdbcPaymentRepository payments = new JdbcPaymentRepository(jdbc);
    final JdbcPaymentGatewayEventRepository eventRepository = new JdbcPaymentGatewayEventRepository(jdbc);
    final ChargeOutcomeApplier applier = new ChargeOutcomeApplier(payments, lifecycle, clock);
    final FakePaymentGateway gateway = new FakePaymentGateway();
    final DefaultSubscriptionCharging charging = new DefaultSubscriptionCharging(gateway, lifecycle, payments, applier,
            new DataSourceTransactionManager(dataSource), PaymentsProperties.of(null), clock);

    PaymentsHarness() {
        settleLivePayments();
    }

    private static HikariDataSource pool() {
        HikariDataSource pool = new HikariDataSource();
        pool.setDataSource(TestDatabase.dataSource());
        pool.setMaximumPoolSize(6);
        pool.setPoolName("PaymentsHarness");
        return pool;
    }

    WebhookIngestService ingestWith(PaymentGateway gatewayForReceive) {
        return new WebhookIngestService(Map.of("imaliway", gatewayForReceive), eventRepository, payments, applier, new ObjectMapper());
    }

    ReconciliationJob reconciliation() {
        return new ReconciliationJob(eventRepository, ingestWith(gateway), payments, applier, gateway, clock);
    }

    UUID provider() {
        return TestDatabase.createProvider(jdbc);
    }

    Subscription pending(long priceCents) {
        return lifecycle.createPending(provider(), TestDatabase.createPlan(jdbc, priceCents), PAYER, SubscriptionFixtures.NO_LIVE_PUSH);
    }

    /** ACTIVE cujo período terminou há {@code endedAgo} (primeira cobrança paga há um mês + {@code endedAgo}). */
    Subscription activeEndedAgo(Duration endedAgo) {
        Subscription subscription = pending(4500);
        Instant paidAt = clock.instant().atZone(pt.servimatch.modules.billing.BillingCalendar.ZONE).minusMonths(1).toInstant()
                .minus(endedAgo).truncatedTo(ChronoUnit.MICROS);
        PaymentApplication applied = SubscriptionFixtures.confirm(lifecycle, subscription.id(), null, paidAt);
        if (applied != PaymentApplication.APPLIED) {
            throw new IllegalStateException("Fixture could not activate the subscription");
        }
        events.clear();
        return lifecycle.findById(subscription.id()).orElseThrow();
    }

    Subscription reload(UUID subscriptionId) {
        return lifecycle.findById(subscriptionId).orElseThrow();
    }

    JdbcPaymentRepository.PaymentRow payment(ChargeRef ref) {
        return payments.findByRef(ref).orElseThrow();
    }

    /** A referência do único pagamento vivo da subscrição (o push que acabou de ser enviado). */
    ChargeRef liveRefOf(UUID subscriptionId) {
        return jdbc.sql("""
                        SELECT transaction_id FROM payment
                        WHERE subscription_id = :id AND status IN ('SUBMITTING', 'PENDING') AND transaction_id IS NOT NULL
                        """)
                .param("id", subscriptionId)
                .query((rs, n) -> new ChargeRef(rs.getString(1).trim()))
                .single();
    }

    List<String> paymentStatuses(UUID subscriptionId) {
        return jdbc.sql("SELECT status FROM payment WHERE subscription_id = :id ORDER BY created_at, id")
                .param("id", subscriptionId).query(String.class).list();
    }

    <T> List<T> eventsOf(Class<T> type) {
        return events.stream().filter(type::isInstance).map(type::cast).toList();
    }

    /** O contentor Postgres é partilhado por toda a JVM: fecha os pushes vivos de outros testes para não entrarem nos lotes deste. */
    final void settleLivePayments() {
        jdbc.sql("UPDATE payment SET status = 'FAILED' WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')").update();
    }

    /** Fora do âmbito deste teste: subscrições vencidas de outros testes não devem entrar no lote de renovação. */
    void parkOtherSubscriptionsDueForRenewal() {
        jdbc.sql("UPDATE subscription SET cancel_at_period_end = true WHERE status = 'ACTIVE' AND current_period_end <= now()").update();
    }

    @Override
    public void close() {
        settleLivePayments();
        dataSource.close();
    }
}
