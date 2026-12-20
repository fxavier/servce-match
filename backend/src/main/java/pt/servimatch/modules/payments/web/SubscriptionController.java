package pt.servimatch.modules.payments.web;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.PaymentInProgressException;
import pt.servimatch.modules.billing.ProviderAccountResolver;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionLifecycle;
import pt.servimatch.modules.billing.SubscriptionPlan;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.payments.ChargeOutcome;
import pt.servimatch.modules.payments.SubscriptionCharging;
import pt.servimatch.modules.payments.web.dto.ChargeAttemptResponse;
import pt.servimatch.modules.payments.web.dto.CreateSubscriptionRequest;
import pt.servimatch.modules.payments.web.dto.PayerAccountRequest;
import pt.servimatch.modules.payments.web.dto.SubscriptionCheckoutResponse;
import pt.servimatch.modules.payments.web.dto.SubscriptionResponse;
import pt.servimatch.platform.error.ProblemDetailsSupport;
import pt.servimatch.platform.error.ProblemType;

import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;

/**
 * Subscrição do prestador autenticado (contrato {@code Subscriptions & Payments}).
 * <b>Nunca</b> ativa a subscrição: o {@code checkout} e o "pagar agora" só enviam o
 * push de pagamento ({@link SubscriptionCharging#charge}); a transição para
 * {@code ACTIVE} só acontece a partir de um pagamento confirmado pelo gateway
 * (webhook verificado ou reconciliação — CLAUDE.md §4).
 *
 * <p>Os pedidos de leitura são <b>só leitura</b> — nunca decidem gating. O
 * <em>gating</em> é sempre resolvido no servidor por
 * {@link SubscriptionLifecycle#isVisibilityEligible}
 * (ADR-0011); estes endpoints só espelham o estado para a UI.
 *
 * <p>O número pagador é PII: sai sempre mascarado, e um número inválido dá
 * {@code 400} sem o repetir no corpo nem em log.
 *
 * <p>Vive em {@code payments} (não em {@code billing}) porque orquestra a chamada ao
 * gateway, respeitando a direção de dependência {@code payments → billing}.
 */
@RestController
public class SubscriptionController {

    private final SubscriptionLifecycle subscriptionLifecycle;
    private final ProviderAccountResolver providerAccountResolver;
    private final SubscriptionCharging subscriptionCharging;

    public SubscriptionController(SubscriptionLifecycle subscriptionLifecycle,
                                  ProviderAccountResolver providerAccountResolver,
                                  SubscriptionCharging subscriptionCharging) {
        this.subscriptionLifecycle = subscriptionLifecycle;
        this.providerAccountResolver = providerAccountResolver;
        this.subscriptionCharging = subscriptionCharging;
    }

    @GetMapping("/v1/subscriptions/me")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> getMySubscription(@AuthenticationPrincipal Jwt jwt) {
        return withMySubscription(jwt, subscription -> ResponseEntity.ok(SubscriptionResponse.from(subscription)));
    }

    @PostMapping("/v1/subscriptions")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> createSubscription(@AuthenticationPrincipal Jwt jwt,
                                                     @Valid @RequestBody CreateSubscriptionRequest request) {
        Optional<PayerAccount> payer = parsePayer(request.payerMsisdn(), request.wallet());
        if (payer.isEmpty()) {
            return invalidPayer();
        }
        Optional<UUID> providerId = providerAccountResolver.resolveProviderId(jwt.getSubject());
        if (providerId.isEmpty()) {
            return unprocessable("Perfil de prestador não encontrado para o utilizador autenticado.");
        }
        Optional<SubscriptionPlan> plan = subscriptionLifecycle.findPlan(request.planId());
        if (plan.isEmpty() || !plan.get().active()) {
            return unprocessable("Plano de subscrição inexistente ou inativo.");
        }

        // Com um push vivo, o pagador está a aprovar um valor concreto: não se muda plano nem pagador por baixo (H1).
        Optional<Subscription> existing = subscriptionLifecycle.findByProvider(providerId.get());
        if (existing.isPresent() && existing.get().status() == SubscriptionStatus.PENDING
                && subscriptionCharging.hasLivePush(existing.get().id())
                && (!existing.get().planId().equals(plan.get().id()) || !payer.get().equals(existing.get().payer()))) {
            return problem(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Conflito de estado",
                    "Existe um pedido de pagamento em curso; aguarde que expire antes de mudar o plano ou o pagador.");
        }

        // O duplo clique reutiliza a PENDING (e o push vivo) em vez de criar uma segunda.
        Subscription subscription;
        try {
            subscription = subscriptionLifecycle.createPending(providerId.get(), plan.get().id(), payer.get(),
                    subscriptionCharging::hasLivePush);
        } catch (IllegalArgumentException planBecameInactive) {
            return unprocessable("Plano de subscrição inexistente ou inativo.");
        } catch (PaymentInProgressException paymentInProgress) {
            return problem(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Conflito de estado",
                    "Existe um pedido de pagamento em curso; aguarde que expire antes de mudar o plano ou o pagador.");
        }
        if (subscription.status() != SubscriptionStatus.PENDING) {
            // Já paga. Um novo checkout cobraria uma segunda vez pelo mesmo período.
            return unprocessable("O prestador já tem uma subscrição em curso.");
        }

        ChargeOutcome outcome = subscriptionCharging.charge(subscription.id());
        if (outcome == ChargeOutcome.NOT_CHARGEABLE) {
            return unprocessable("Não há nada a cobrar nesta subscrição.");
        }
        if (outcome == ChargeOutcome.THROTTLED) {
            return throttled(subscription.id());
        }
        Subscription current = subscriptionLifecycle.findById(subscription.id()).orElse(subscription);
        return ResponseEntity.status(HttpStatus.CREATED).body(SubscriptionCheckoutResponse.of(
                current.id(), current.status().name(), payer.get(), outcome.name()));
    }

    @PostMapping("/v1/subscriptions/me/payments")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> payNow(@AuthenticationPrincipal Jwt jwt) {
        return withMySubscription(jwt, subscription -> {
            ChargeOutcome outcome = subscriptionCharging.charge(subscription.id());
            if (outcome == ChargeOutcome.NOT_CHARGEABLE) {
                return problem(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Conflito de estado",
                        "Não há nada a pagar agora nesta subscrição.");
            }
            if (outcome == ChargeOutcome.THROTTLED) {
                return throttled(subscription.id());
            }
            PayerAccount payer = subscriptionLifecycle.findById(subscription.id()).orElse(subscription).payer();
            return ResponseEntity.status(HttpStatus.ACCEPTED).body(ChargeAttemptResponse.of(outcome.name(), payer));
        });
    }

    @PutMapping("/v1/subscriptions/me/payer")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> changePayer(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PayerAccountRequest request) {
        Optional<PayerAccount> payer = parsePayer(request.payerMsisdn(), request.wallet());
        if (payer.isEmpty()) {
            return invalidPayer();
        }
        return withMySubscription(jwt, subscription -> {
            if (!payer.get().equals(subscription.payer()) && subscriptionCharging.hasLivePush(subscription.id())) {
                return problem(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Conflito de estado",
                        "Existe um pedido de pagamento em curso; aguarde que expire antes de mudar o pagador.");
            }
            return mutate(() -> subscriptionLifecycle.changePayer(subscription.id(), payer.get()));
        });
    }

    @PostMapping("/v1/subscriptions/me/non-renewal")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> declareNonRenewal(@AuthenticationPrincipal Jwt jwt) {
        return withMySubscription(jwt, subscription -> mutate(() -> subscriptionLifecycle.declareNonRenewal(subscription.id())));
    }

    @DeleteMapping("/v1/subscriptions/me/non-renewal")
    @PreAuthorize("hasRole('PROVIDER')")
    public ResponseEntity<Object> withdrawNonRenewal(@AuthenticationPrincipal Jwt jwt) {
        return withMySubscription(jwt, subscription -> mutate(() -> subscriptionLifecycle.withdrawNonRenewal(subscription.id())));
    }

    private ResponseEntity<Object> mutate(java.util.function.Supplier<Subscription> change) {
        try {
            return ResponseEntity.ok(SubscriptionResponse.from(change.get()));
        } catch (IllegalStateException notAllowed) {
            return problem(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Conflito de estado",
                    "A subscrição não está num estado que permita esta operação.");
        }
    }

    /** Resolve a subscrição mais recente do prestador autenticado; sem prestador ou sem subscrição → 404. */
    private ResponseEntity<Object> withMySubscription(Jwt jwt, Function<Subscription, ResponseEntity<Object>> action) {
        return providerAccountResolver.resolveProviderId(jwt.getSubject())
                .flatMap(subscriptionLifecycle::findMostRecentByProvider)
                .map(action)
                .orElseGet(this::subscriptionNotFound);
    }

    private static Optional<PayerAccount> parsePayer(String msisdn, String wallet) {
        try {
            return Optional.of(new PayerAccount(Msisdn.parse(msisdn), MobileWallet.valueOf(wallet)));
        } catch (IllegalArgumentException | NullPointerException invalid) {
            return Optional.empty();
        }
    }

    private ResponseEntity<Object> invalidPayer() {
        // Sem ecoar o número: o corpo e os logs nunca o contêm.
        return problem(HttpStatus.BAD_REQUEST, ProblemType.VALIDATION, "Dados inválidos",
                "O número pagador ou a carteira são inválidos.");
    }

    private ResponseEntity<Object> subscriptionNotFound() {
        return problem(HttpStatus.NOT_FOUND, ProblemType.NOT_FOUND, "Subscrição não encontrada",
                "O prestador autenticado nunca subscreveu nenhum plano.");
    }

    /**
     * Limite de pushes (M1). O contrato não documenta 429 nestes endpoints: responde-se 409 com
     * {@code Retry-After} até o {@code api-contract} o acrescentar.
     */
    private ResponseEntity<Object> throttled(UUID subscriptionId) {
        long seconds = subscriptionCharging.retryAfter(subscriptionId).map(wait -> Math.max(1, (wait.toMillis() + 999) / 1000)).orElse(60L);
        ProblemDetail detail = ProblemDetailsSupport.of(HttpStatus.CONFLICT, ProblemType.CONFLICT, "Demasiados pedidos de pagamento",
                "Foram pedidos demasiados pagamentos para esta subscrição; tente mais tarde.");
        return ResponseEntity.status(HttpStatus.CONFLICT).header("Retry-After", Long.toString(seconds))
                .contentType(MediaType.APPLICATION_PROBLEM_JSON).body(detail);
    }

    private ResponseEntity<Object> unprocessable(String detail) {
        return problem(HttpStatus.UNPROCESSABLE_ENTITY, ProblemType.VALIDATION, "Pedido não processável", detail);
    }

    private ResponseEntity<Object> problem(HttpStatus status, String type, String title, String detail) {
        ProblemDetail problemDetail = ProblemDetailsSupport.of(status, type, title, detail);
        return ResponseEntity.status(status).contentType(MediaType.APPLICATION_PROBLEM_JSON).body(problemDetail);
    }
}
