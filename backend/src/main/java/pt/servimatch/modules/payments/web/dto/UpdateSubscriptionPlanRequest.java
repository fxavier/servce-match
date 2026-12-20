package pt.servimatch.modules.payments.web.dto;

import com.fasterxml.jackson.databind.JsonNode;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** Corpo de {@code PUT /v1/admin/subscription-plans/{code}} (contrato {@code UpdateSubscriptionPlan}); todos os campos obrigatórios.
 * {@code maxCategories}/{@code maxAreas} são obrigatórios mas anuláveis (null = ilimitado): por isso são
 * {@link JsonNode}, que distingue chave ausente ({@code null} Java → 400) de {@code null} explícito ({@code NullNode}). */
public record UpdateSubscriptionPlanRequest(
        @NotBlank @Size(max = 120) String name,
        @NotNull @Valid MoneyDto price,
        @NotNull JsonNode maxCategories,
        @NotNull JsonNode maxAreas,
        @NotNull @Min(0) @Max(100) Integer rankingBoost,
        @NotNull Boolean hasBadge,
        @NotNull Boolean active) {
}
