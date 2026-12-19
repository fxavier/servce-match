import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Smartphone } from 'lucide-react';
import { Button } from '../../components/ui/Button';
import { ErrorState } from '../../components/ui/ErrorState';
import { Field } from '../../components/ui/Field';
import { Input } from '../../components/ui/Input';
import { formatMoney } from '../../lib/money';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { PaymentWallet, SubscriptionPlan } from '../../services/types';
import { POLL_INTERVAL_MS, PUSH_TTL_MS, SUBSCRIPTION_QUERY_KEY, phaseFor, usePayNow, type PushPhase } from './pushFlow';
import { COUNTRY_PREFIX, PAYER_NUMBER_PATTERN, WALLET_OPTIONS, onlyDigits, toMsisdn, walletForDigits } from './payer';


/** Estado "confirme no telemóvel": faz poll a `GET /v1/subscriptions/me` até ACTIVE ou ao fim do TTL. */
export function ConfirmOnPhone({ phase }: { phase: Extract<PushPhase, { kind: 'waiting' }> }) {
  const queryClient = useQueryClient();
  const [expired, setExpired] = useState(false);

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
    const timer = setTimeout(() => setExpired(true), remaining);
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
  if (expired) {
    return (
      <p role="alert" className="surface-card mt-6 p-5 text-body text-foreground">
        O pedido expirou sem confirmação. Pode tentar de novo.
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

export interface PushCheckoutProps {
  plan: SubscriptionPlan;
  /** Avisa a página quando há um pedido push em curso (para esconder "Pagar agora"). */
  onPendingChange?: (pending: boolean) => void;
}

/** Escolher plano: número, carteira, confirmar no telemóvel (ADR-0018). */
export function PushCheckout({ plan, onPendingChange }: PushCheckoutProps) {
  const [digits, setDigits] = useState('');
  const [wallet, setWallet] = useState<PaymentWallet | undefined>(undefined);
  const [walletTouched, setWalletTouched] = useState(false);
  const [numberError, setNumberError] = useState<string | undefined>(undefined);
  const [phase, setPhase] = useState<PushPhase>({ kind: 'idle' });
  const onPendingChangeRef = useRef(onPendingChange);
  onPendingChangeRef.current = onPendingChange;

  useEffect(() => {
    onPendingChangeRef.current?.(phase.kind === 'waiting');
  }, [phase.kind]);

  const createMutation = useMutation({
    mutationFn: (input: { digits: string; wallet: PaymentWallet }) =>
      services.subscriptions.create({ planId: plan.id, payerMsisdn: toMsisdn(input.digits), wallet: input.wallet }),
    onSuccess: (checkout) => setPhase(phaseFor(checkout)),
    // O número completo nunca é mostrado nem guardado depois de submetido.
    onSettled: () => setDigits(''),
  });
  const payNowMutation = usePayNow((outcome) => setPhase(phaseFor(outcome)));

  function handleDigits(value: string) {
    const next = onlyDigits(value);
    setDigits(next);
    setNumberError(undefined);
    const suggested = walletForDigits(next);
    if (!walletTouched && suggested) setWallet(suggested);
  }

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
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
        <Field id="payer-number" label="Número de telemóvel" required error={numberError} hint="O pedido de pagamento chega a este número.">
          <div className="flex items-center gap-2">
            <span aria-hidden="true" className="font-mono text-body text-muted">
              {COUNTRY_PREFIX}
            </span>
            <Input
              id="payer-number"
              inputMode="numeric"
              autoComplete="off"
              maxLength={9}
              value={digits}
              onChange={(event) => handleDigits(event.target.value)}
              invalid={Boolean(numberError)}
              placeholder="841234567"
            />
          </div>
        </Field>

        <fieldset>
          <legend className="text-sm font-medium text-foreground">Carteira móvel</legend>
          <div className="mt-2 flex flex-wrap gap-4">
            {WALLET_OPTIONS.map((option) => (
              <label key={option.value} className="flex min-h-11 items-center gap-2 text-body text-foreground">
                <input
                  type="radio"
                  name="payer-wallet"
                  value={option.value}
                  checked={wallet === option.value}
                  onChange={() => {
                    setWallet(option.value);
                    setWalletTouched(true);
                  }}
                />
                {option.label}
              </label>
            ))}
          </div>
        </fieldset>

        {createMutation.isError ? <ErrorState problem={toProblem(createMutation.error)} /> : null}

        <Button type="submit" loading={busy} className="self-start">
          Pagar {formatMoney(plan.price)}
        </Button>
      </form>

      {phase.kind === 'waiting' ? <ConfirmOnPhone phase={phase} /> : null}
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
