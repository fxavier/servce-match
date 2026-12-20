package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;

/**
 * "Webhooks perdem-se; a reconciliação é a rede de segurança, não um extra"
 * (skill {@code payment-webhook-hardening}). Três tarefas, todas em lotes
 * limitados e todas a aplicar pelo mesmo {@link ChargeOutcomeApplier}:
 *
 * <ol>
 *   <li><b>Pushes vivos:</b> cada pagamento {@code SUBMITTING}/{@code PENDING} com mais
 *       de 2 minutos é comparado com {@code gateway.status(ref)} — cobre a perda total
 *       do webhook e eventos sem a nossa referência;</li>
 *   <li><b>Pushes expirados:</b> passada a folga depois de {@code expires_at}, o que o
 *       gateway ainda dá por pendente (ou desconhece) fecha-se como {@code EXPIRED},
 *       libertando o ciclo; sem resposta do gateway não se fecha nada;</li>
 *   <li><b>Eventos presos:</b> eventos já verificados à chegada mas não concluídos
 *       ({@code RECEIVED}/{@code FAILED}) voltam a ser aplicados, sem reverificar
 *       (a assinatura exigiria os cabeçalhos originais).</li>
 * </ol>
 */
@Component
public class ReconciliationJob {

    private static final Logger log = LoggerFactory.getLogger(ReconciliationJob.class);

    /** Placeholder único do cron: usado pelo {@code @Scheduled} e por {@code ReconciliationCadenceCheck}. */
    static final String CRON = "${SERVIMATCH_PAYMENTS_RECONCILIATION_CRON:0 */10 * * * *}";

    static final int BATCH = 100;
    static final Duration LIVE_AFTER = Duration.ofMinutes(2);

    /**
     * Idade máxima de um evento ainda retentável. A causa normal de um evento por
     * correlacionar é ordem de chegada, que se resolve em segundos ou minutos; um dia é
     * folga larga e impede reprocessar para sempre o que nunca há de correlacionar.
     */
    static final Duration RETRY_WINDOW = Duration.ofDays(1);

    private final JdbcPaymentGatewayEventRepository eventRepository;
    private final WebhookIngestService webhookIngestService;
    private final JdbcPaymentRepository paymentRepository;
    private final ChargeOutcomeApplier applier;
    private final PaymentGateway gateway;
    private final Clock clock;

    @Autowired
    public ReconciliationJob(JdbcPaymentGatewayEventRepository eventRepository,
                             WebhookIngestService webhookIngestService,
                             JdbcPaymentRepository paymentRepository,
                             ChargeOutcomeApplier applier,
                             @Qualifier("imaliway") PaymentGateway gateway) {
        this(eventRepository, webhookIngestService, paymentRepository, applier, gateway, Clock.systemUTC());
    }

    public ReconciliationJob(JdbcPaymentGatewayEventRepository eventRepository,
                             WebhookIngestService webhookIngestService,
                             JdbcPaymentRepository paymentRepository,
                             ChargeOutcomeApplier applier,
                             PaymentGateway gateway,
                             Clock clock) {
        this.eventRepository = eventRepository;
        this.webhookIngestService = webhookIngestService;
        this.paymentRepository = paymentRepository;
        this.applier = applier;
        this.gateway = gateway;
        this.clock = clock;
    }

    @Scheduled(cron = CRON)
    public void reconcile() {
        retryStuckEvents();
        settleExpiredPushes();
        reconcileLivePushes();
    }

    private void retryStuckEvents() {
        Instant now = clock.instant();
        List<JdbcPaymentGatewayEventRepository.StoredEvent> stuck =
                eventRepository.findStaleUnprocessed(now.minus(LIVE_AFTER), now.minus(RETRY_WINDOW), BATCH);
        for (JdbcPaymentGatewayEventRepository.StoredEvent event : stuck) {
            log.info("Reconciliation: retrying stuck payment gateway event (id={}, gateway={})", event.id(), event.gateway());
            webhookIngestService.reprocess(event);
        }
    }

    private void settleExpiredPushes() {
        Instant cutoff = clock.instant().minus(DefaultSubscriptionCharging.EXPIRY_SLACK);
        for (ChargeRef ref : paymentRepository.findExpiredLive(cutoff, BATCH)) {
            guarded(ref, () -> applier.settleExpired(ref, gateway.status(ref)));
        }
    }

    private void reconcileLivePushes() {
        Instant cutoff = clock.instant().minus(LIVE_AFTER);
        for (ChargeRef ref : paymentRepository.findLiveOlderThan(cutoff, BATCH)) {
            guarded(ref, () -> {
                ChargeStatus status = gateway.status(ref);
                log.info("Reconciliation: comparing a live charge with the gateway (ref={}, gateway={})", ref, status.getClass().getSimpleName());
                applier.apply(ref, status);
            });
        }
    }

    /** Uma cobrança que falha não pára as restantes do lote. */
    private void guarded(ChargeRef ref, Runnable work) {
        try {
            work.run();
        } catch (RuntimeException e) {
            log.error("Reconciliation failed for a charge (correlation_id={}, ref={}, error={})",
                    CorrelationIdSupport.currentOrNull(), ref, e.getClass().getSimpleName());
        }
    }
}
