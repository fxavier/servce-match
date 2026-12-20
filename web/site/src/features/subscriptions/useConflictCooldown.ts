import { useCallback, useEffect, useId, useState } from 'react';
import { retryAfterSecondsOf, type ProblemDetails } from '../../lib/problem';

/**
 * 409 em `POST /v1/subscriptions` e `POST /v1/subscriptions/me/payments`: já há um
 * pagamento em curso ou o limite de pushes foi atingido. Com `Retry-After` a ação
 * fica bloqueada até ao prazo; sem ele mostra-se apenas o aviso (o servidor decide).
 */
export type ConflictKind = 'checkout' | 'payNow';

const FALLBACK_MESSAGE: Record<ConflictKind, string> = {
  checkout: 'Já há um pagamento em curso para esta subscrição. Enquanto decorre, não é possível alterar o plano nem o número pagador. Aguarde alguns minutos.',
  payNow: 'Já há um pagamento em curso ou não há nada para pagar neste momento. Aguarde alguns minutos ou atualize a página.',
};
const AVAILABLE_MESSAGE = 'Já pode tentar novamente.';

export interface ConflictGate {
  /** `true` enquanto o `Retry-After` não passou. */
  blocked: boolean;
  /** Mensagem pt-MZ a anunciar, ou `undefined` sem conflito ativo. */
  message: string | undefined;
  /** Id do elemento da mensagem, para `aria-describedby` nos botões. */
  messageId: string;
  /** Regista um erro de mutação; devolve `true` se era um 409 tratado aqui. */
  capture: (error: unknown, kind: ConflictKind) => boolean;
  clear: () => void;
}

export function formatWait(seconds: number): string {
  const minutes = Math.ceil(seconds / 60);
  return minutes <= 1 ? 'menos de 1 min' : `${minutes} min`;
}

export function useConflictCooldown(): ConflictGate {
  const messageId = useId();
  const [conflict, setConflict] = useState<{ until: number | undefined; kind: ConflictKind } | undefined>(undefined);
  const [now, setNow] = useState(() => Date.now());

  const until = conflict?.until;
  const waiting = until !== undefined && now < until;

  useEffect(() => {
    if (until === undefined) return;
    const timer = setInterval(() => {
      const current = Date.now();
      setNow(current);
      if (current >= until) clearInterval(timer);
    }, 1_000);
    return () => clearInterval(timer);
  }, [until]);

  const capture = useCallback((error: unknown, kind: ConflictKind) => {
    const problem = error as Partial<ProblemDetails> | null;
    if (problem?.status !== 409) {
      setConflict(undefined);
      return false;
    }
    const seconds = retryAfterSecondsOf(problem as ProblemDetails);
    const current = Date.now();
    setNow(current);
    // Sem prazo (ausente ou 0): não há contagem decrescente, mostra-se o aviso sem bloquear.
    setConflict({ until: seconds === undefined || seconds <= 0 ? undefined : current + seconds * 1_000, kind });
    return true;
  }, []);

  const clear = useCallback(() => setConflict(undefined), []);

  let message: string | undefined;
  if (conflict) {
    if (until === undefined) message = FALLBACK_MESSAGE[conflict.kind];
    else if (!waiting) message = AVAILABLE_MESSAGE;
    else message = `Já há um pagamento em curso ou atingiu o limite de tentativas. Tente novamente dentro de ${formatWait((until - now) / 1_000)}.`;
  }

  return { blocked: waiting, message, messageId, capture, clear };
}

/** Props para um botão que fica focável (`aria-disabled`) mas inerte enquanto bloqueado. */
export function gatedProps(gate: ConflictGate, onClick: () => void) {
  return {
    onClick: () => {
      if (!gate.blocked) onClick();
    },
    'aria-disabled': gate.blocked || undefined,
    'aria-describedby': gate.message ? gate.messageId : undefined,
    className: gate.blocked ? 'opacity-50 cursor-not-allowed' : undefined,
  };
}
