package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.payments.GatewayCode;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.modules.payments.ReconciledPaymentState;
import pt.servimatch.modules.payments.ReconciliationReference;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Job de reconciliação (ADR-0007, skill {@code payment-webhook-hardening}):
 * "webhooks perdem-se; a reconciliação é a rede de segurança, não um
 * extra". Duas responsabilidades distintas:
 *
 * <ol>
 *   <li><b>Retentar processamento pendente:</b> eventos já persistidos e
 *       com assinatura verificada, mas que falharam a aplicar ao domínio
 *       (ex.: indisponibilidade transitória da BD) — ver
 *       {@link WebhookIngestService#reprocess}.</li>
 *   <li><b>Comparar estado local vs. gateway:</b> para subscrições em
 *       {@code PENDING}/{@code ACTIVE}/{@code PAST_DUE}, consulta o
 *       gateway (fonte de verdade do pagamento) pela referência mais
 *       recente e corrige divergências — cobre a perda total do
 *       webhook, não apenas falhas de processamento já registadas.</li>
 * </ol>
 */
@Component
public class ReconciliationJob {

    private static final Logger log = LoggerFactory.getLogger(ReconciliationJob.class);

    private final JdbcPaymentGatewayEventRepository eventRepository;
    private final WebhookIngestService webhookIngestService;
    private final SubscriptionLifecycle subscriptionLifecycle;
    private final JdbcPaymentRepository paymentRepository;
    private final GatewayRegistry gatewayRegistry;

    public ReconciliationJob(JdbcPaymentGatewayEventRepository eventRepository,
                              WebhookIngestService webhookIngestService,
                              SubscriptionLifecycle subscriptionLifecycle,
                              JdbcPaymentRepository paymentRepository,
                              GatewayRegistry gatewayRegistry) {
        this.eventRepository = eventRepository;
        this.webhookIngestService = webhookIngestService;
        this.subscriptionLifecycle = subscriptionLifecycle;
        this.paymentRepository = paymentRepository;
        this.gatewayRegistry = gatewayRegistry;
    }

    @Scheduled(cron = "${SERVIMATCH_PAYMENTS_RECONCILIATION_CRON:0 */10 * * * *}")
    public void reconcile() {
        retryStuckEvents();
        reconcileAgainstGateway();
    }

    /**
     * Idade máxima de um evento ainda retentável — ver
     * {@code findStaleUnprocessed}. A causa normal de um evento por
     * correlacionar é ordem de chegada, que se resolve em segundos ou
     * minutos; um dia é folga larga. Manter uma janela de semanas fazia a
     * reconciliação reprocessar indefinidamente eventos que nunca hão de
     * correlacionar (ex.: subscrição criada fora deste sistema).
     */
    private static final Duration RETRY_WINDOW = Duration.ofDays(1);

    private void retryStuckEvents() {
        Instant now = Instant.now();
        List<JdbcPaymentGatewayEventRepository.StoredEvent> stuck =
                eventRepository.findStaleUnprocessed(now.minus(Duration.ofMinutes(2)), now.minus(RETRY_WINDOW));
        for (JdbcPaymentGatewayEventRepository.StoredEvent event : stuck) {
            log.info("Reconciliation: retrying stuck payment gateway event (id={}, gateway={})", event.id(), event.gateway());
            webhookIngestService.reprocess(event);
        }
    }

    private void reconcileAgainstGateway() {
        for (SubscriptionStatus status : List.of(SubscriptionStatus.PENDING, SubscriptionStatus.ACTIVE, SubscriptionStatus.PAST_DUE)) {
            for (Subscription subscription : subscriptionLifecycle.findByStatus(status)) {
                reconcileOne(subscription);
            }
        }
    }

    private void reconcileOne(Subscription subscription) {
        // Passa-se o que se sabe; é o adaptador que escolhe o que consultar.
        // Passar aqui só o último gatewayPaymentId era o defeito: após o
        // primeiro ciclo esse id é o da Checkout Session, um objeto histórico
        // que lê "paid" para sempre (ver ReconciliationReference).
        ReconciliationReference reference = ReconciliationReference.of(
                subscription.gatewaySubscriptionId(),
                paymentRepository.latestGatewayPaymentId(subscription.id()).orElse(null));
        if (reference.isEmpty()) {
            return;
        }
        Optional<PaymentGateway> gateway = GatewayCode.fromValue(subscription.gateway()).flatMap(gatewayRegistry::find);
        if (gateway.isEmpty()) {
            return;
        }
        ReconciledPaymentState state = gateway.get().reconcile(reference);
        Instant now = Instant.now();
        switch (state.status()) {
            case PAID -> {
                if (subscription.status() != SubscriptionStatus.ACTIVE) {
                    // Só se corrige com o período REAL do gateway. Reativar
                    // reutilizando o período local repunha ACTIVE com um período
                    // já expirado: sem visibilidade (SubscriptionVisibilitySql
                    // exige período válido) e fora do alcance do PastDueSweepJob,
                    // que seleciona por PAST_DUE. Seria um limbo pior do que a
                    // divergência que se queria corrigir.
                    if (state.hasPeriod()) {
                        log.warn("Reconciliation correcting divergence: gateway reports PAID, local status={}, subscriptionId={}",
                                subscription.status(), subscription.id());
                        subscriptionLifecycle.activate(subscription.id(),
                                state.currentPeriodStart().orElseThrow(),
                                state.currentPeriodEnd().orElseThrow(),
                                now);
                    } else {
                        log.warn("Reconciliation found divergence but gateway reported no current period; leaving status={} untouched for subscriptionId={}",
                                subscription.status(), subscription.id());
                    }
                }
            }
            case FAILED -> {
                if (subscription.status() == SubscriptionStatus.ACTIVE || subscription.status() == SubscriptionStatus.PENDING) {
                    log.warn("Reconciliation correcting divergence: gateway reports FAILED, local status={}, subscriptionId={}",
                            subscription.status(), subscription.id());
                    subscriptionLifecycle.markPastDue(subscription.id(), now);
                }
            }
            case CANCELED -> {
                if (!subscription.status().isTerminal()) {
                    log.warn("Reconciliation correcting divergence: gateway reports CANCELED, local status={}, subscriptionId={}",
                            subscription.status(), subscription.id());
                    subscriptionLifecycle.cancel(subscription.id(), now);
                }
            }
            case PENDING, UNKNOWN -> {
                // Nada a corrigir: ou ainda por pagar do lado do gateway, ou a
                // consulta falhou (não é sinal de divergência, é indisponibilidade).
            }
        }
    }
}
