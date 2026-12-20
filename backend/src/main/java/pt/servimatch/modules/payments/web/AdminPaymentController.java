package pt.servimatch.modules.payments.web;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import pt.servimatch.modules.payments.internal.PaymentReviewService;
import pt.servimatch.modules.payments.web.dto.AdminPaymentDto;
import pt.servimatch.modules.payments.web.dto.ResolvePaymentReviewRequest;
import pt.servimatch.platform.error.ProblemDetailsSupport;
import pt.servimatch.platform.error.ProblemType;

import java.util.UUID;

/**
 * Fila de revisão manual de pagamentos (ADR-0018 D16, issue #22). Só {@code ADMIN}: duas barreiras, o
 * {@code /v1/admin/**} do {@code SecurityConfig} e o {@code @PreAuthorize}. A {@code Idempotency-Key} é honrada
 * pelo {@code IdempotencyFilter} da plataforma (por principal + rota): repetir devolve a resposta original.
 * Resolver não altera a subscrição.
 */
@RestController
public class AdminPaymentController {

    static final String NOT_FLAGGED = ProblemType.BASE_URI + "payment-not-flagged-for-review";
    static final String ALREADY_RESOLVED = ProblemType.BASE_URI + "payment-review-already-resolved";

    private final PaymentReviewService reviews;

    public AdminPaymentController(PaymentReviewService reviews) {
        this.reviews = reviews;
    }

    @GetMapping("/v1/admin/payments")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Object> list(@RequestParam(required = false) Boolean requiresManualReview,
                                       @RequestParam(required = false) String cursor,
                                       @RequestParam(required = false, defaultValue = "20") int limit) {
        try {
            return ResponseEntity.ok(AdminPaymentDto.from(
                    reviews.list(requiresManualReview, cursor, Math.min(Math.max(limit, 1), 100))));
        } catch (PaymentReviewService.InvalidCursorException invalid) {
            return problem(HttpStatus.BAD_REQUEST, ProblemType.VALIDATION, "Dados inválidos", "Cursor inválido.");
        }
    }

    @PostMapping("/v1/admin/payments/{paymentId}/review-resolution")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Object> resolve(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID paymentId,
                                          @Valid @RequestBody ResolvePaymentReviewRequest request) {
        PaymentReviewService.Resolution result = reviews.resolve(paymentId, request.outcome().name(), request.note(), jwt.getSubject());
        return switch (result) {
            case PaymentReviewService.Resolution.Resolved resolved -> ResponseEntity.ok(AdminPaymentDto.from(resolved.payment()));
            case PaymentReviewService.Resolution.Rejected rejected -> switch (rejected.failure()) {
                case NOT_FOUND -> problem(HttpStatus.NOT_FOUND, ProblemType.NOT_FOUND, "Pagamento não encontrado",
                        "Não existe nenhum pagamento com esse identificador.");
                case NOT_FLAGGED -> problem(HttpStatus.CONFLICT, NOT_FLAGGED, "Pagamento não marcado para revisão",
                        "Este pagamento não está marcado para revisão manual.");
                case ALREADY_RESOLVED -> problem(HttpStatus.CONFLICT, ALREADY_RESOLVED, "Revisão já resolvida",
                        "A revisão manual deste pagamento já foi resolvida.");
            };
        };
    }

    private static ResponseEntity<Object> problem(HttpStatus status, String type, String title, String detail) {
        ProblemDetail body = ProblemDetailsSupport.of(status, type, title, detail);
        return ResponseEntity.status(status).contentType(MediaType.APPLICATION_PROBLEM_JSON).body(body);
    }
}
