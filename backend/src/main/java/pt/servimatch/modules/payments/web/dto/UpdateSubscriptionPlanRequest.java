package pt.servimatch.modules.payments.web.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** Corpo de {@code PUT /v1/admin/subscription-plans/{code}} (contrato {@code UpdateSubscriptionPlan}); todos os campos obrigatórios. */
public record UpdateSubscriptionPlanRequest(
        @NotBlank @Size(max = 120) String name,
        @NotNull @Valid MoneyDto price,
        @Min(1) Integer maxCategories,
        @Min(1) Integer maxAreas,
        @NotNull @Min(0) @Max(100) Integer rankingBoost,
        @NotNull Boolean hasBadge,
        @NotNull Boolean active) {
}
