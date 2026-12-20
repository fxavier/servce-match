package pt.servimatch.modules.payments.web;

import com.fasterxml.jackson.databind.JsonNode;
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
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import pt.servimatch.modules.billing.PlanChanges;
import pt.servimatch.modules.billing.SubscriptionPlanAdministration;
import pt.servimatch.modules.payments.web.dto.SubscriptionPlanDto;
import pt.servimatch.modules.payments.web.dto.UpdateSubscriptionPlanRequest;
import pt.servimatch.modules.users.UsersApi;
import pt.servimatch.platform.error.ProblemDetailsSupport;
import pt.servimatch.platform.error.ProblemType;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Gestão dos planos existentes pelo administrador (ADR-0019). A escrita e a auditoria vivem em
 * {@code billing}; o controlador está em {@code payments.web} porque só este módulo pode usar
 * {@code users} (o ator da auditoria é um {@code users.id}). O papel é verificado antes de
 * resolver o ator ou carregar o plano, para que um 403 não revele se o plano existe.
 */
@RestController
public class AdminSubscriptionPlanController {

    private final SubscriptionPlanAdministration administration;
    private final UsersApi usersApi;

    public AdminSubscriptionPlanController(SubscriptionPlanAdministration administration, UsersApi usersApi) {
        this.administration = administration;
        this.usersApi = usersApi;
    }

    @GetMapping("/v1/admin/subscription-plans")
    @PreAuthorize("hasRole('ADMIN')")
    public List<SubscriptionPlanDto> listAll() {
        return administration.listAll().stream().map(SubscriptionPlanDto::from).toList();
    }

    @PutMapping("/v1/admin/subscription-plans/{code}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Object> update(@AuthenticationPrincipal Jwt jwt, @PathVariable String code,
                                         @Valid @RequestBody UpdateSubscriptionPlanRequest request) {
        PlanChanges changes;
        try {
            changes = new PlanChanges(request.name(), request.price().amountCents(), request.price().currency(),
                    limit(request.maxCategories(), "maxCategories"), limit(request.maxAreas(), "maxAreas"), request.rankingBoost(),
                    request.hasBadge(), request.active());
        } catch (IllegalArgumentException invalid) {
            // A mensagem é só o nome do campo: nunca ecoa o valor recebido.
            return problem(HttpStatus.BAD_REQUEST, ProblemType.VALIDATION, "Dados inválidos",
                    "Valor inválido no campo " + invalid.getMessage() + ".");
        }
        UUID adminUserId = usersApi.ensureProvisioned(jwt);
        Optional<ResponseEntity<Object>> updated = administration.update(code, changes, adminUserId)
                .map(plan -> ResponseEntity.ok((Object) SubscriptionPlanDto.from(plan)));
        return updated.orElseGet(() -> problem(HttpStatus.NOT_FOUND, ProblemType.NOT_FOUND,
                "Plano não encontrado", "Não existe nenhum plano com esse código."));
    }

    /** null explícito = ilimitado; qualquer outro valor tem de ser um inteiro (o mínimo é validado em PlanChanges). */
    private static Integer limit(JsonNode node, String field) {
        if (node.isNull()) {
            return null;
        }
        if (!node.canConvertToInt() || !node.isIntegralNumber()) {
            throw new IllegalArgumentException(field);
        }
        return node.intValue();
    }

    private static ResponseEntity<Object> problem(HttpStatus status, String type, String title, String detail) {
        ProblemDetail body = ProblemDetailsSupport.of(status, type, title, detail);
        return ResponseEntity.status(status).contentType(MediaType.APPLICATION_PROBLEM_JSON).body(body);
    }
}
