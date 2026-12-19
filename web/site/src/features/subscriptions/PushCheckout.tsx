import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Smartphone } from 'lucide-react';
import { Button } from '../../components/ui/Button';
import { ErrorState } from '../../components/ui/ErrorState';
import { formatMoney } from '../../lib/money';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { PaymentWallet, SubscriptionPlan } from '../../services/types';
import { POLL_INTERVAL_MS, PUSH_TTL_MS, SUBSCRIPTION_QUERY_KEY, phaseFor, usePayNow, type PushPhase } from './pushFlow';
import { PAYER_NUMBER_PATTERN, toMsisdn, walletForDigits } from './payer';
import { PayerFields, type PayerValue } from './PayerFields';


/** Estado "confirme no telemóvel": faz poll a `GET /v1/subscriptions/me` até ACTIVE ou ao fim do TTL. */
export function ConfirmOnPhone({ phase, onExpired }: { phase: Extract<PushPhase, { kind: 'waiting' }>; onExpired: () => void }) {
  const queryClient = useQueryClient();
  const onExpiredRef = useRef(onExpired);
  onExpiredRef.current = onExpired;

  const query = useQuery({
    queryKey: SUBSCRIPTION_QUERY_KEY,
    queryFn: () => services.subscriptions.current(),
    refetchInterval: (q) =>
      q.state.data?.status === 'ACTIVE' || Date.now() - phase.startedAt >= PUSH_TTL_MS ? false : POLL_INTERVAL_MS,
  });
  const active = query.data?.status === 'ACTIVE';

  useEffect(() => {
    if (active) return;
    const remaining = Math.max(0, PUSH_TTL_MS - (Date.now() - phase.startedAt));
    const timer = setTimeout(() => onExpiredRef.current(), remaining);
    return () => clearTimeout(timer);
  }, [active, phase.startedAt]);

  useEffect(() => {
    if (active) void queryClient.invalidateQueries({ queryKey: ['subscription-plans'] });
  }, [active, queryClient]);

  if (active) {
    return (
      <p role="status" className="surface-card mt-6 p-5 text-body font-medium text-success">
        Subscrição ativa. Obrigado!
      </p>
    );
  }
  return (
    <div role="status" className="surface-card mt-6 flex items-start gap-3 p-5">
      <Smartphone aria-hidden="true" className="mt-0.5 size-5 shrink-0 text-orange-500" strokeWidth={1.5} />
      <div>
        {phase.unknown ? (
          <p className="text-body font-medium text-foreground">A aguardar confirmação</p>
        ) : (
          <p className="text-body font-medium text-foreground">Confirme o pagamento no telemóvel (número {phase.maskedMsisdn})</p>
        )}
        <p className="mt-1 text-caption text-muted">
          {phase.unknown ? 'Ainda não recebemos resposta do operador; vamos continuar a verificar.' : 'Aceite o pedido no seu telemóvel e introduza o PIN.'} Esta
          página atualiza sozinha.
        </p>
      </div>
    </div>
  );
}

/** Pedido recusado pelo gateway, com nova tentativa via `POST /v1/subscriptions/me/payments`. */
export function RejectedNotice({ maskedMsisdn, onRetry, pending }: { maskedMsisdn: string; onRetry: () => void; pending: boolean }) {
  return (
    <div role="alert" className="surface-card mt-6 flex flex-col items-start gap-3 border-orange-500/30 p-5">
      <p className="text-body text-foreground">
        O pagamento a partir do número {maskedMsisdn} foi recusado (saldo, conta ou limite). Verifique e tente de novo, ou altere o número pagador.
      </p>
      <Button type="button" variant="outline" size="sm" onClick={onRetry} loading={pending}>
        Tentar de novo
      </Button>
    </div>
  );
}

/** Pedido sem confirmação dentro do TTL: volta a oferecer a cobrança via `POST /v1/subscriptions/me/payments`. */
export function ExpiredNotice({ onRetry, pending }: { onRetry: () => void; pending: boolean }) {
  return (
    <div role="alert" className="surface-card mt-6 flex flex-col items-start gap-3 p-5">
      <p className="text-body text-foreground">O pedido expirou sem confirmação. Pode tentar de novo.</p>
      <Button type="button" variant="outline" size="sm" onClick={onRetry} loading={pending}>
        Tentar de novo
      </Button>
    </div>
  );
}

export interface PushCheckoutProps {
  plan: SubscriptionPlan;
  /** Avisa a página quando há um pedido push em curso (para esconder "Pagar agora"). */
  onPendingChange?: (pending: boolean) => void;
}

/** Escolher plano: número, carteira, confirmar no telemóvel (ADR-0018). */
export function PushCheckout({ plan, onPendingChange }: PushCheckoutProps) {
  const [payer, setPayer] = useState<PayerValue>({ digits: '', wallet: undefined });
  const [numberError, setNumberError] = useState<string | undefined>(undefined);
  const [phase, setPhase] = useState<PushPhase>({ kind: 'idle' });
  const onPendingChangeRef = useRef(onPendingChange);
  onPendingChangeRef.current = onPendingChange;

  useEffect(() => {
    onPendingChangeRef.current?.(phase.kind === 'waiting');
  }, [phase.kind]);

  const createMutation = useMutation({
    mutationFn: (input: { digits: string; wallet: PaymentWallet }) =>
      services.subscriptions.create({ planId: plan.id, payerMsisdn: toMsisdn(input.digits), wallet: input.wallet }, crypto.randomUUID()),
    onSuccess: (checkout) => setPhase(phaseFor(checkout)),
    // O número completo nunca é mostrado nem guardado depois de submetido.
    onSettled: () => setPayer((previous) => ({ ...previous, digits: '' })),
  });
  const payNowMutation = usePayNow((outcome) => setPhase(phaseFor(outcome)));

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const { digits, wallet } = payer;
    if (!PAYER_NUMBER_PATTERN.test(digits)) {
      setNumberError('Introduza os 9 dígitos do número, por exemplo 84 123 4567.');
      return;
    }
    const chosen = wallet ?? walletForDigits(digits);
    if (!chosen) {
      setNumberError('Escolha a carteira móvel.');
      return;
    }
    setPhase({ kind: 'idle' });
    createMutation.mutate({ digits, wallet: chosen });
  }

  const busy = createMutation.isPending;

  return (
    <section aria-labelledby="push-checkout-title" className="surface-card mt-6 p-5">
      <h3 id="push-checkout-title" className="text-card-title font-display font-semibold text-foreground">
        Pagar o plano {plan.name} — {formatMoney(plan.price)}/mês
      </h3>
      <form onSubmit={handleSubmit} noValidate className="mt-4 flex flex-col gap-4">
        <PayerFields
          id="payer"
          numberLabel="Número de telemóvel"
          required
          value={payer}
          onChange={(next) => {
            setNumberError(undefined);
            setPayer(next);
          }}
          error={numberError}
          hint="O pedido de pagamento chega a este número."
        />

        {createMutation.isError ? <ErrorState problem={toProblem(createMutation.error)} /> : null}

        <Button type="submit" loading={busy} className="self-start">
          Pagar {formatMoney(plan.price)}
        </Button>
      </form>

      {phase.kind === 'waiting' ? <ConfirmOnPhone phase={phase} onExpired={() => setPhase({ kind: 'expired' })} /> : null}
      {phase.kind === 'expired' ? <ExpiredNotice onRetry={() => payNowMutation.mutate()} pending={payNowMutation.isPending} /> : null}
      {phase.kind === 'rejected' ? (
        <RejectedNotice maskedMsisdn={phase.maskedMsisdn} onRetry={() => payNowMutation.mutate()} pending={payNowMutation.isPending} />
      ) : null}
      {payNowMutation.isError ? (
        <div className="mt-4">
          <ErrorState problem={toProblem(payNowMutation.error)} />
        </div>
      ) : null}
    </section>
  );
}
