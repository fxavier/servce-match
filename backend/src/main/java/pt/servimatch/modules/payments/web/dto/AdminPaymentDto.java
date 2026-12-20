package pt.servimatch.modules.payments.web.dto;

import pt.servimatch.modules.payments.internal.PaymentReviewService;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Espelha {@code AdminPayment}. O pagador sai só como {@link MaskedPayerDto}: o número completo nunca é lido para aqui. */
public record AdminPaymentDto(UUID id, UUID subscriptionId, UUID providerId, Instant cycleStart, MoneyDto amount,
                              String status, boolean requiresManualReview, String reviewReason, MaskedPayerDto payer,
                              Instant createdAt, Resolution resolution) {

    /** Espelha {@code PaymentReviewResolution}. */
    public record Resolution(String outcome, String note, Instant reviewedAt, String reviewedBy) {
    }

    /** Espelha {@code AdminPaymentPage}. */
    public record Page(List<AdminPaymentDto> items, PageMeta page) {
    }

    public record PageMeta(String nextCursor) {
    }

    public static AdminPaymentDto from(PaymentReviewService.AdminPayment payment) {
        var row = payment.row();
        Resolution resolution = row.reviewOutcome() == null ? null
                : new Resolution(row.reviewOutcome(), row.reviewNote(), row.reviewedAt(), row.reviewedBy());
        return new AdminPaymentDto(row.id(), row.subscriptionId(), row.providerId(), row.cycleStart(),
                new MoneyDto(row.amountCents(), row.currency()), row.status(), row.requiresManualReview(),
                row.reviewReason(), payment.payer() == null ? null : MaskedPayerDto.from(payment.payer()),
                row.createdAt(), resolution);
    }

    public static Page from(PaymentReviewService.Page page) {
        return new Page(page.items().stream().map(AdminPaymentDto::from).toList(), new PageMeta(page.nextCursor()));
    }
}
