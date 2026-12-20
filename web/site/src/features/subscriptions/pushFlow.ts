import { useMutation } from '@tanstack/react-query';
import { services } from '../../services';
import type { ChargeAttemptStatus } from '../../services/types';

/** TTL do pedido de pagamento no telemóvel (ADR-0018 D17). */
export const PUSH_TTL_MS = 15 * 60_000;
export const POLL_INTERVAL_MS = 5_000;

export const SUBSCRIPTION_QUERY_KEY = ['subscription-current'] as const;

export interface PushOutcome {
  chargeStatus: ChargeAttemptStatus;
  maskedMsisdn: string;
}

/** Fase do pagamento: só se guarda o número **mascarado** devolvido pela API. */
export type PushPhase =
  | { kind: 'idle' }
  | { kind: 'waiting'; maskedMsisdn: string; unknown: boolean; startedAt: number }
  | { kind: 'rejected'; maskedMsisdn: string }
  | { kind: 'expired' };

export function phaseFor(outcome: PushOutcome): PushPhase {
  if (outcome.chargeStatus === 'PAYER_REJECTED') return { kind: 'rejected', maskedMsisdn: outcome.maskedMsisdn };
  return {
    kind: 'waiting',
    maskedMsisdn: outcome.maskedMsisdn,
    unknown: outcome.chargeStatus === 'OUTCOME_UNKNOWN',
    startedAt: Date.now(),
  };
}

/** Mutação "pagar agora": nova chave de idempotência por intenção de clique. */
export function usePayNow(onOutcome: (outcome: PushOutcome) => void, onError?: (error: unknown) => void) {
  return useMutation({
    mutationFn: () => services.subscriptions.payNow(crypto.randomUUID()),
    onSuccess: (result) => onOutcome(result),
    onError: (error) => onError?.(error),
  });
}

