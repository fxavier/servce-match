package pt.servimatch.modules.payments.internal;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;
import pt.servimatch.modules.payments.PaymentGateway;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * Receção de um webhook de pagamento, na ordem exigida pela skill
 * {@code payment-webhook-hardening}:
 *
 * <ol>
 *   <li>{@link PaymentGateway#receive}: assinatura, <i>timestamp</i> e <i>parsing</i>
 *       fundidos — sem {@link Inbound.Verified} nada chega ao domínio;</li>
 *   <li>rejeitado → quarentena sob chave sintética (nunca sob o {@code raw_event_id}
 *       alegado: um evento forjado não pode ocupar a linha do genuíno) e fim;</li>
 *   <li>verificado → persistido em bruto, de forma idempotente, <b>antes</b> de
 *       processar ({@code UNIQUE(gateway, raw_event_id)}); linha existente = duplicado;</li>
 *   <li>só com linha nova aplica-se o desfecho, pelo {@link ChargeOutcomeApplier}
 *       (o mesmo código da reconciliação e da resposta síncrona).</li>
 * </ol>
 *
 * <p>Deliberadamente sem {@code @Transactional}: o evento fica gravado (e
 * confirmado) antes de o domínio ser tocado; uma falha a aplicar marca-o
 * {@code FAILED} para a reconciliação o retomar, em vez de se perder dentro de uma
 * transação revertida.
 */
@Service
public class WebhookIngestService {

    private static final Logger log = LoggerFactory.getLogger(WebhookIngestService.class);

    private final Map<String, PaymentGateway> gateways;
    private final JdbcPaymentGatewayEventRepository eventRepository;
    private final JdbcPaymentRepository paymentRepository;
    private final ChargeOutcomeApplier applier;
    private final ObjectMapper objectMapper;

    public WebhookIngestService(Map<String, PaymentGateway> gateways,
                                JdbcPaymentGatewayEventRepository eventRepository,
                                JdbcPaymentRepository paymentRepository,
                                ChargeOutcomeApplier applier,
                                ObjectMapper objectMapper) {
        this.gateways = gateways;
        this.eventRepository = eventRepository;
        this.paymentRepository = paymentRepository;
        this.applier = applier;
        this.objectMapper = objectMapper;
    }

    public IngestOutcome ingest(String gatewayName, byte[] rawBody, Map<String, String> headers) {
        PaymentGateway gateway = gatewayName == null ? null : gateways.get(gatewayName);
        if (gateway == null) {
            return IngestOutcome.of(IngestOutcome.Result.UNKNOWN_GATEWAY);
        }
        return switch (gateway.receive(rawBody, headers)) {
            case Inbound.Rejected rejected -> reject(gatewayName, rejected, rawBody);
            case Inbound.Verified verified -> accept(gatewayName, verified, rawBody);
        };
    }

    private IngestOutcome reject(String gatewayName, Inbound.Rejected rejected, byte[] rawBody) {
        // Nunca sob a chave (gateway, raw_event_id) real: ver JdbcPaymentGatewayEventRepository.
        eventRepository.insertQuarantined(gatewayName, rejected.eventIdHint(), null, quarantineSummary(rawBody));
        log.warn("Payment webhook rejected (correlation_id={}, gateway={}, reason={})",
                CorrelationIdSupport.currentOrNull(), gatewayName, rejected.reason());
        return IngestOutcome.of(rejected.malformed() ? IngestOutcome.Result.BAD_REQUEST : IngestOutcome.Result.UNAUTHORIZED);
    }

    private IngestOutcome accept(String gatewayName, Inbound.Verified verified, byte[] rawBody) {
        Optional<UUID> inserted = eventRepository.insertVerified(gatewayName, verified.eventId(), verified.eventType(),
                safeJson(rawBody), verified.ref().map(ChargeRef::value).orElse(null));
        if (inserted.isEmpty()) {
            log.info("Duplicate payment gateway event ignored (correlation_id={}, gateway={})",
                    CorrelationIdSupport.currentOrNull(), gatewayName);
            return IngestOutcome.of(IngestOutcome.Result.DUPLICATE);
        }
        UUID eventRowId = inserted.get();
        try {
            applyVerified(eventRowId, verified);
        } catch (RuntimeException unexpected) {
            // Nunca um 500 sem rasto: fica FAILED e a reconciliação retenta. 2xx para o gateway não repetir em cascata.
            log.error("Payment webhook processing failed, will be retried by reconciliation (correlation_id={}, gateway={}, error={})",
                    CorrelationIdSupport.currentOrNull(), gatewayName, unexpected.getClass().getSimpleName());
            eventRepository.markFailed(eventRowId, "processing error");
        }
        return IngestOutcome.of(IngestOutcome.Result.PROCESSED);
    }

    private void applyVerified(UUID eventRowId, Inbound.Verified verified) {
        if (verified.status() instanceof ChargeStatus.Unreachable) {
            eventRepository.markIgnored(eventRowId, "unrecognized event type");
            return;
        }
        if (verified.ref().isEmpty()) {
            // Sem a nossa referência no evento (TODO-PAYTEK): fica RECEIVED; a reconciliação consulta os pushes vivos.
            log.info("Payment event without a charge reference left for reconciliation (correlation_id={}, eventRowId={})",
                    CorrelationIdSupport.currentOrNull(), eventRowId);
            return;
        }
        ChargeRef ref = verified.ref().get();
        if (paymentRepository.findByRef(ref).isEmpty()) {
            eventRepository.markIgnored(eventRowId, "unknown transaction");
            return;
        }
        applier.apply(ref, verified.status());
        eventRepository.markProcessed(eventRowId);
    }

    /**
     * Reaplica um evento já persistido e verificado, mas não concluído
     * ({@code RECEIVED}/{@code FAILED}) — usado pela reconciliação. Não volta a
     * verificar a assinatura (precisaria dos cabeçalhos originais): só reaplica o
     * que já foi verificado à chegada, reconstruindo o desfecho do tipo guardado.
     */
    public void reprocess(JdbcPaymentGatewayEventRepository.StoredEvent stored) {
        if (!stored.signatureVerified() || stored.transactionId() == null) {
            return;
        }
        Optional<ChargeStatus> status = statusOfStoredType(stored.eventType(), stored.receivedAt());
        if (status.isEmpty()) {
            return;
        }
        try {
            ChargeRef ref = new ChargeRef(stored.transactionId());
            if (paymentRepository.findByRef(ref).isEmpty()) {
                eventRepository.markIgnored(stored.id(), "unknown transaction");
                return;
            }
            applier.apply(ref, status.get());
            eventRepository.markProcessed(stored.id());
        } catch (RuntimeException e) {
            log.error("Reconciliation reprocessing failed (correlation_id={}, eventId={}, error={})",
                    CorrelationIdSupport.currentOrNull(), stored.id(), e.getClass().getSimpleName());
            eventRepository.markFailed(stored.id(), "processing error");
        }
    }

    private static Optional<ChargeStatus> statusOfStoredType(String eventType, Instant receivedAt) {
        if (eventType == null) {
            return Optional.empty();
        }
        return switch (eventType.toLowerCase(Locale.ROOT)) {
            case "payment.success" -> Optional.of(new ChargeStatus.Succeeded(receivedAt));
            case "payment.failed" -> Optional.of(new ChargeStatus.Failed("REJECTED"));
            case "payment.expired" -> Optional.of(new ChargeStatus.Expired());
            case "payment.pending" -> Optional.of(new ChargeStatus.Pending());
            default -> Optional.empty();
        };
    }

    /**
     * O corpo de um webhook não autenticado nunca é gravado (M2): só a impressão SHA-256 e o tamanho,
     * suficientes para correlacionar tentativas sem guardar o que um atacante enviou.
     */
    private String quarantineSummary(byte[] rawBody) {
        byte[] body = rawBody == null ? new byte[0] : rawBody;
        try {
            String hash = java.util.HexFormat.of().formatHex(java.security.MessageDigest.getInstance("SHA-256").digest(body));
            return objectMapper.writeValueAsString(java.util.Map.of("sha256", hash, "size", body.length));
        } catch (Exception e) {
            return "{\"unavailable\":true}";
        }
    }

    private String safeJson(byte[] rawBody) {
        try {
            objectMapper.readTree(rawBody);
            return new String(rawBody, StandardCharsets.UTF_8);
        } catch (Exception notJson) {
            try {
                return objectMapper.writeValueAsString(new String(rawBody, StandardCharsets.UTF_8));
            } catch (Exception e) {
                return "\"unreadable payload\"";
            }
        }
    }
}
