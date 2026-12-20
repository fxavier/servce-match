package pt.servimatch.modules.payments.internal;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;

import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Proxy;
import java.time.Instant;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * A corrida TOCTOU: o push lê o preço acordado e só depois grava o pagamento; um checkout do mesmo plano
 * (depois de uma subida de preço) não vê essa linha por gravar e reapreçaria a subscrição. O intercalar é
 * forçado com barreiras: a thread do push pára <b>depois</b> de {@code beginCharge} e antes de gravar.
 */
class CheckoutRaceIntegrationTest {

    private final PaymentsHarness h = new PaymentsHarness();
    private final ExecutorService pool = Executors.newFixedThreadPool(2);

    @AfterEach
    void close() {
        pool.shutdownNow();
        h.close();
    }

    /** Delega tudo em {@code h.lifecycle}; depois de {@code beginCharge} sinaliza e espera autorização. */
    private SubscriptionLifecycle pausingAfterBeginCharge(CountDownLatch afterRead, CountDownLatch proceed) {
        return (SubscriptionLifecycle) Proxy.newProxyInstance(getClass().getClassLoader(), new Class<?>[] {SubscriptionLifecycle.class},
                (proxy, method, args) -> {
                    try {
                        Object result = method.invoke(h.lifecycle, args);
                        if (method.getName().equals("beginCharge")) {
                            afterRead.countDown();
                            if (!proceed.await(15, TimeUnit.SECONDS)) {
                                throw new IllegalStateException("test barrier timed out");
                            }
                        }
                        return result;
                    } catch (InvocationTargetException e) {
                        throw e.getCause();
                    }
                });
    }

    @Test
    void aSamePlanCheckoutRacingTheOpeningOfAPushNeverRepricesUnderIt() throws Exception {
        Subscription subscription = h.pending(4500);
        h.jdbc.sql("UPDATE subscription_plan SET price_amount_cents = 9900 WHERE id = :id").param("id", subscription.planId()).update();
        CountDownLatch afterRead = new CountDownLatch(1);
        CountDownLatch proceed = new CountDownLatch(1);
        CountDownLatch checkoutStarted = new CountDownLatch(1);
        DefaultSubscriptionCharging racing = new DefaultSubscriptionCharging(h.gateway, pausingAfterBeginCharge(afterRead, proceed),
                h.payments, h.applier, new DataSourceTransactionManager(h.dataSource), PaymentsProperties.of(null), h.clock);

        Future<?> push = pool.submit(() -> racing.charge(subscription.id()));
        assertThat(afterRead.await(10, TimeUnit.SECONDS)).as("push read the price").isTrue();
        Future<?> checkout = pool.submit(() -> {
            checkoutStarted.countDown();
            return CheckoutRaceIntegrationTest.this.checkout(subscription);
        });
        assertThat(checkoutStarted.await(10, TimeUnit.SECONDS)).isTrue();
        awaitSomeBackendWaitingOnALock(); // o checkout chegou ao cadeado; só então se liberta o push
        proceed.countDown();
        push.get(15, TimeUnit.SECONDS);
        checkout.get(15, TimeUnit.SECONDS);

        ChargeRef ref = h.liveRefOf(subscription.id());
        h.applier.apply(ref, new ChargeStatus.Succeeded(Instant.now()));
        assertThat(h.reload(subscription.id()).status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(h.payment(ref).requiresManualReview()).isFalse();
    }

    /** Sondagem limitada de {@code pg_stat_activity}: falha com mensagem clara se nenhum backend esperar por um cadeado. */
    private void awaitSomeBackendWaitingOnALock() throws InterruptedException {
        long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(5);
        while (System.nanoTime() < deadline) {
            Long waiting = h.jdbc.sql("SELECT count(*) FROM pg_stat_activity WHERE wait_event_type = 'Lock' AND datname = current_database()")
                    .query(Long.class).single();
            if (waiting != null && waiting > 0) {
                return;
            }
            Thread.sleep(20);
        }
        throw new AssertionError("no backend was ever observed waiting on a lock: the checkout never reached the subscription row lock");
    }

    @Test
    void aCheckoutWhoseSubscriptionBecameActiveWhileWaitingForTheLockReturnsItAsIs() throws Exception {
        Subscription subscription = h.pending(4500);
        CountDownLatch holding = new CountDownLatch(1);
        CountDownLatch release = new CountDownLatch(1);
        org.springframework.transaction.support.TransactionTemplate tx =
                new org.springframework.transaction.support.TransactionTemplate(new DataSourceTransactionManager(h.dataSource));
        Future<?> holder = pool.submit(() -> tx.executeWithoutResult(status -> {
            h.subscriptionRepository.lockById(subscription.id());
            holding.countDown();
            try {
                if (!release.await(15, TimeUnit.SECONDS)) {
                    throw new IllegalStateException("test barrier timed out");
                }
            } catch (InterruptedException e) {
                throw new IllegalStateException(e);
            }
            Instant start = Instant.now();
            h.subscriptionRepository.applyFirstPayment(subscription.id(), start, start.plusSeconds(3600), 4500L);
        }));
        assertThat(holding.await(10, TimeUnit.SECONDS)).isTrue();
        Future<Subscription> checkout = pool.submit(() -> (Subscription) checkout(subscription));
        awaitSomeBackendWaitingOnALock();
        release.countDown();
        holder.get(15, TimeUnit.SECONDS);

        Subscription returned = checkout.get(15, TimeUnit.SECONDS);

        assertThat(returned.status()).isEqualTo(SubscriptionStatus.ACTIVE);
        assertThat(returned.planId()).isEqualTo(subscription.planId());
        assertThat(returned.agreedAmountCents()).isEqualTo(4500L);
    }

    private Object checkout(Subscription subscription) {
        return h.lifecycle.createPending(subscription.providerId(), subscription.planId(), PaymentsHarness.PAYER,
                h.payments::hasLivePush);
    }
}
