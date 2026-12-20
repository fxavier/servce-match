package pt.servimatch.modules.payments.web.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Corpo de {@code POST /v1/admin/payments/{paymentId}/review-resolution} ({@code ResolvePaymentReview}).
 * O {@code outcome} é um enum do contrato: um valor desconhecido não desserializa e dá 400.
 */
public record ResolvePaymentReviewRequest(@NotNull Outcome outcome, @NotBlank @Size(max = 2000) String note) {

    public enum Outcome { REFUNDED_EXTERNALLY, NO_ACTION_NEEDED }
}
