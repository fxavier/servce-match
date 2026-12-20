package pt.servimatch.testsupport;

import org.springframework.jdbc.core.simple.JdbcClient;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.PaymentApplication;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.internal.NonRenewalPeriodEndJob;

import java.time.Instant;
import java.util.UUID;

/**
 * Leva uma subscrição aos estados {@code ACTIVE} e {@code CANCELLED} pelo
 * caminho de produção do módulo {@code billing} (ADR-0011 D9; CLAUDE.md §5),
 * sem {@code INSERT}/{@code UPDATE} de {@code subscription.status}.
 *
 * <p>{@code ACTIVE}: {@link SubscriptionLifecycle#createPending} +
 * {@link SubscriptionLifecycle#confirmPayment} (o mesmo método que o webhook
 * iMaliWay assinado invoca; a cadeia webhook → confirmPayment está provada em
 * {@code pt.servimatch.modules.payments.internal.WebhookIngestServiceIntegrationTest}).
 * {@code CANCELLED}: {@link SubscriptionLifecycle#declareNonRenewal} + o
 * {@link NonRenewalPeriodEndJob} (ADR-0018 D4); a única escrita direta é a do
 * <em>tempo</em> (recuar o período), nunca a do estado (o estado {@code EXPIRED}
 * foi removido, D29).
 */
public final class SubscriptionFixtures {

    /** Número de teste sintético no formato Vodacom/M-Pesa ({@code +2588[2-7]xxxxxxx}). */
    private static final PayerAccount PAYER = new PayerAccount(Msisdn.parse("+258840000099"), MobileWallet.MPESA);

    /** Predicado explícito "nenhum push vivo": estes testes não têm {@code payments} a responder pelo facto. */
    public static final java.util.function.Predicate<UUID> NO_LIVE_PUSH = subscriptionId -> false;

    private SubscriptionFixtures() {
    }

    /**
     * Confirma o pagamento pelo montante acordado da própria subscrição, lido pela API pública de
     * {@code billing} (a verificação de montante de produção passa, sem inventar um valor).
     */
    public static PaymentApplication confirm(SubscriptionLifecycle lifecycle, UUID subscriptionId, Instant cycleStart,
                                             Instant paidAt) {
        long agreed = lifecycle.findById(subscriptionId).orElseThrow().agreedAmountCents();
        return lifecycle.confirmPayment(subscriptionId, cycleStart, paidAt, agreed);
    }

    /** {@code PENDING → ACTIVE} (período de um mês a partir de agora) num plano descartável a 500,00 MT. */
    public static Subscription activate(SubscriptionLifecycle lifecycle, JdbcClient jdbc, UUID providerId) {
        return activate(lifecycle, providerId, TestDatabase.createPlan(jdbc, 50_000));
    }

    /** {@code PENDING → ACTIVE} num plano existente (por exemplo um plano semeado). */
    public static Subscription activate(SubscriptionLifecycle lifecycle, UUID providerId, UUID planId) {
        Subscription pending = lifecycle.createPending(providerId, planId, PAYER, NO_LIVE_PUSH);
        PaymentApplication applied = confirm(lifecycle, pending.id(), null, Instant.now());
        if (applied != PaymentApplication.APPLIED) {
            throw new IllegalStateException("Fixture could not activate the subscription: " + applied);
        }
        return lifecycle.findById(pending.id()).orElseThrow();
    }

    /**
     * {@code ACTIVE → CANCELLED} pela não-renovação: declara-a, recua o período
     * para já ter terminado (única escrita direta, de tempo) e corre o job.
     */
    public static void cancelThroughNonRenewal(SubscriptionLifecycle lifecycle, NonRenewalPeriodEndJob job,
                                               JdbcClient jdbc, UUID providerId) {
        Subscription current = lifecycle.findByProvider(providerId).orElseThrow();
        lifecycle.declareNonRenewal(current.id());
        jdbc.sql("""
                        UPDATE subscription
                        SET current_period_start = now() - interval '31 days',
                            current_period_end   = now() - interval '1 hour'
                        WHERE id = :id
                        """)
                .param("id", current.id())
                .update();
        job.run();
        Subscription after = lifecycle.findById(current.id()).orElseThrow();
        if (after.status() != pt.servimatch.modules.billing.SubscriptionStatus.CANCELLED) {
            throw new IllegalStateException("Fixture could not cancel the subscription: " + after.status());
        }
    }
}
