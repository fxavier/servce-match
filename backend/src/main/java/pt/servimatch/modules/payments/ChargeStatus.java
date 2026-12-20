package pt.servimatch.modules.payments;

import java.time.Instant;

/**
 * O único vocabulário de desfecho de uma cobrança (ADR-0018 D12): resposta
 * síncrona, webhook e reconciliação produzem os mesmos valores e passam pelo
 * mesmo {@code ChargeOutcomeApplier}. Os códigos de falha são neutros face ao
 * fornecedor (ex.: {@code INSUFFICIENT_BALANCE}, {@code ACCOUNT_INVALID},
 * {@code REJECTED}, {@code LIMIT_REACHED}, {@code BLOCKED}, {@code INVALID_AMOUNT},
 * {@code AMOUNT_UNAVAILABLE}).
 */
public sealed interface ChargeStatus {

    /** Pedido vivo, à espera de o pagador aprovar no telemóvel. */
    record Pending() implements ChargeStatus {
    }

    /** Pagamento confirmado em {@code at}. */
    record Succeeded(Instant at) implements ChargeStatus {
    }

    /** O gateway recusou ou o pagador rejeitou. */
    record Failed(String reasonCode) implements ChargeStatus {
    }

    /** O pedido expirou sem aprovação. */
    record Expired() implements ChargeStatus {
    }

    /** O gateway não conhece a referência (o pedido pode nunca ter chegado). */
    record NotFound() implements ChargeStatus {
    }

    /** Sem resposta conclusiva (rede, configuração, resposta inesperada). Nunca muda estado. */
    record Unreachable(String reason) implements ChargeStatus {
    }
}
