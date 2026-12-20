package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.time.Clock;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Fila de revisão manual de pagamentos (ADR-0018 D16, issue #22): listagem e resolução pelo administrador.
 * Resolver só regista o desfecho em {@code payment}: <b>nunca</b> chama {@code billing}, pelo que não reativa,
 * não estende o período nem reembolsa (o reembolso é feito fora do sistema).
 *
 * <p>PII: o número pagador sai daqui já mascarado ({@link PayerAccount#toString()} e o DTO usam a forma
 * mascarada); o texto da nota nunca vai a log.
 */
@Service
public class PaymentReviewService {

    private static final Logger log = LoggerFactory.getLogger(PaymentReviewService.class);

    /** Um pagamento para a vista administrativa; {@code payer} é o da subscrição, ou {@code null}. */
    public record AdminPayment(JdbcPaymentRepository.AdminPaymentRow row, PayerAccount payer) {
    }

    public record Page(List<AdminPayment> items, String nextCursor) {
    }

    /** Cursor que não descodifica: o chamador responde 400. */
    public static final class InvalidCursorException extends RuntimeException {
        InvalidCursorException() {
            super("Invalid cursor");
        }
    }

    public enum Failure { NOT_FOUND, NOT_FLAGGED, ALREADY_RESOLVED }

    public sealed interface Resolution {
        record Resolved(AdminPayment payment) implements Resolution {
        }

        record Rejected(Failure failure) implements Resolution {
        }
    }

    private final JdbcPaymentRepository payments;
    private final SubscriptionLifecycle billing;
    private final Clock clock;

    public PaymentReviewService(JdbcPaymentRepository payments, SubscriptionLifecycle billing) {
        this.payments = payments;
        this.billing = billing;
        this.clock = Clock.systemUTC();
    }

    /** {@code cursor} inválido: {@link InvalidCursorException}. */
    public Page list(Boolean requiresManualReview, String cursor, int limit) {
        PaymentCursorCodec.Position after = PaymentCursorCodec.decode(cursor).orElse(null);
        List<JdbcPaymentRepository.AdminPaymentRow> rows = payments.findAdminPage(requiresManualReview, after, limit + 1);
        boolean hasMore = rows.size() > limit;
        List<JdbcPaymentRepository.AdminPaymentRow> page = hasMore ? rows.subList(0, limit) : rows;
        String nextCursor = hasMore
                ? PaymentCursorCodec.encode(page.getLast().createdAt(), page.getLast().id())
                : null;
        return new Page(page.stream().map(this::withPayer).toList(), nextCursor);
    }

    public Resolution resolve(UUID paymentId, String outcome, String note, String adminSub) {
        boolean updated = payments.resolveReview(paymentId, outcome, note, adminSub, clock.instant());
        Optional<JdbcPaymentRepository.AdminPaymentRow> current = payments.findAdminById(paymentId);
        if (current.isEmpty()) {
            return new Resolution.Rejected(Failure.NOT_FOUND);
        }
        JdbcPaymentRepository.AdminPaymentRow row = current.get();
        if (!updated) {
            return new Resolution.Rejected(row.reviewOutcome() != null ? Failure.ALREADY_RESOLVED : Failure.NOT_FLAGGED);
        }
        // Auditoria: quem, o quê, qual o pagamento e o pedido. Sem a nota e sem o número pagador.
        log.info("Payment manual review resolved (correlation_id={}, adminSub={}, paymentId={}, outcome={})",
                CorrelationIdSupport.currentOrNull(), adminSub, paymentId, outcome);
        return new Resolution.Resolved(withPayer(row));
    }

    /** O pagador não está em {@code payment}: é o da subscrição (preço e pagador acordados ao criar/alterar). */
    private AdminPayment withPayer(JdbcPaymentRepository.AdminPaymentRow row) {
        PayerAccount payer = row.subscriptionId() == null ? null
                : billing.findById(row.subscriptionId()).map(s -> s.payer()).orElse(null);
        return new AdminPayment(row, payer);
    }
}
