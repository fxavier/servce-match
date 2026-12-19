import { useState, type FormEvent } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { Badge } from '../../components/ui/Badge';
import { Button } from '../../components/ui/Button';
import { ErrorState } from '../../components/ui/ErrorState';
import { Field } from '../../components/ui/Field';
import { Input } from '../../components/ui/Input';
import { formatDate } from '../../lib/dates';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { PaymentWallet, Subscription } from '../../services/types';
import { COUNTRY_PREFIX, PAYER_NUMBER_PATTERN, WALLET_OPTIONS, onlyDigits, toMsisdn, walletForDigits, walletLabel } from './payer';
import { ConfirmOnPhone, RejectedNotice } from './PushCheckout';
import { SUBSCRIPTION_QUERY_KEY, phaseFor, usePayNow, type PushPhase } from './pushFlow';

const STATUS_LABEL: Record<string, string> = {
  PENDING: 'Pendente',
  ACTIVE: 'Ativa',
  PAST_DUE: 'Pagamento em atraso',
  EXPIRED: 'Expirada',
  CANCELLED: 'Cancelada',
};

export interface SubscriptionManagerProps {
  subscription: Subscription;
  /** Há um pedido de checkout em curso na página: não oferecer "Pagar agora". */
  checkoutInFlight?: boolean;
}

/**
 * Estado atual, "Pagar agora", troca de pagador e não-renovação. A UI espelha
 * o estado devolvido pelo servidor; a não-renovação não é cancelamento.
 */
export function SubscriptionManager({ subscription, checkoutInFlight = false }: SubscriptionManagerProps) {
  const queryClient = useQueryClient();
  const [phase, setPhase] = useState<PushPhase>({ kind: 'idle' });
  const [editingPayer, setEditingPayer] = useState(false);

  const payNow = usePayNow((outcome) => setPhase(phaseFor(outcome)));

  const renewalMutation = useMutation({
    mutationFn: () => (subscription.cancelAtPeriodEnd ? services.subscriptions.withdrawNonRenewal() : services.subscriptions.declareNonRenewal()),
    onSuccess: (updated) => queryClient.setQueryData(SUBSCRIPTION_QUERY_KEY, updated),
  });

  const canPayNow = (subscription.status === 'PAST_DUE' || subscription.status === 'PENDING') && phase.kind !== 'waiting' && !checkoutInFlight;
  const terminal = subscription.status === 'EXPIRED' || subscription.status === 'CANCELLED';

  return (
    <div className="surface-card mt-6 flex flex-col gap-4 p-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <p className="text-caption text-muted">Estado atual</p>
          <Badge tone={subscription.status === 'ACTIVE' ? 'success' : 'accent'} className="mt-1.5">
            {STATUS_LABEL[subscription.status]}
          </Badge>
        </div>
        {subscription.currentPeriodStart && subscription.currentPeriodEnd ? (
          <p className="text-caption text-muted">
            Período atual: {formatDate(subscription.currentPeriodStart)} — {formatDate(subscription.currentPeriodEnd)}
          </p>
        ) : null}
      </div>

      {subscription.status === 'PAST_DUE' && subscription.graceEndsAt ? (
        <p className="text-body text-foreground">Pagamento em atraso. Prazo de graça até {formatDate(subscription.graceEndsAt)}.</p>
      ) : null}

      {subscription.payer ? (
        <p className="text-body text-muted">
          Pagador: {subscription.payer.maskedMsisdn} ({walletLabel(subscription.payer.wallet)})
        </p>
      ) : null}

      {subscription.cancelAtPeriodEnd ? <p className="text-body text-muted">Não será renovada no fim do período atual.</p> : null}

      {canPayNow ? (
        <Button type="button" className="self-start" loading={payNow.isPending} onClick={() => payNow.mutate()}>
          Pagar agora
        </Button>
      ) : null}
      {phase.kind === 'waiting' ? <ConfirmOnPhone phase={phase} /> : null}
      {phase.kind === 'rejected' ? <RejectedNotice maskedMsisdn={phase.maskedMsisdn} onRetry={() => payNow.mutate()} pending={payNow.isPending} /> : null}
      {payNow.isError ? <ErrorState problem={toProblem(payNow.error)} /> : null}

      {!terminal ? (
        <div className="flex flex-wrap gap-3">
          <Button type="button" variant="outline" size="sm" onClick={() => setEditingPayer((value) => !value)} aria-expanded={editingPayer}>
            Alterar pagador
          </Button>
          <Button type="button" variant="ghost" size="sm" loading={renewalMutation.isPending} onClick={() => renewalMutation.mutate()}>
            {subscription.cancelAtPeriodEnd ? 'Retomar renovação' : 'Não renovar no fim do período'}
          </Button>
        </div>
      ) : null}
      {renewalMutation.isError ? <ErrorState problem={toProblem(renewalMutation.error)} /> : null}

      {editingPayer ? <PayerForm onDone={() => setEditingPayer(false)} /> : null}
    </div>
  );
}

function PayerForm({ onDone }: { onDone: () => void }) {
  const queryClient = useQueryClient();
  const [digits, setDigits] = useState('');
  const [wallet, setWallet] = useState<PaymentWallet | undefined>(undefined);
  const [touched, setTouched] = useState(false);
  const [error, setError] = useState<string | undefined>(undefined);

  const mutation = useMutation({
    mutationFn: (input: { digits: string; wallet: PaymentWallet }) =>
      services.subscriptions.changePayer({ payerMsisdn: toMsisdn(input.digits), wallet: input.wallet }),
    onSuccess: (updated) => {
      queryClient.setQueryData(SUBSCRIPTION_QUERY_KEY, updated);
      onDone();
    },
    onSettled: () => setDigits(''),
  });

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const chosen = wallet ?? walletForDigits(digits);
    if (!PAYER_NUMBER_PATTERN.test(digits) || !chosen) {
      setError('Introduza os 9 dígitos do número e escolha a carteira.');
      return;
    }
    mutation.mutate({ digits, wallet: chosen });
  }

  return (
    <form onSubmit={handleSubmit} noValidate className="flex flex-col gap-4 border-t border-line pt-4">
      <Field id="new-payer-number" label="Novo número pagador" error={error}>
        <div className="flex items-center gap-2">
          <span aria-hidden="true" className="font-mono text-body text-muted">
            {COUNTRY_PREFIX}
          </span>
          <Input
            id="new-payer-number"
            inputMode="numeric"
            autoComplete="off"
            maxLength={9}
            value={digits}
            invalid={Boolean(error)}
            onChange={(event) => {
              const next = onlyDigits(event.target.value);
              setDigits(next);
              setError(undefined);
              const suggested = walletForDigits(next);
              if (!touched && suggested) setWallet(suggested);
            }}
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
                name="new-payer-wallet"
                value={option.value}
                checked={wallet === option.value}
                onChange={() => {
                  setWallet(option.value);
                  setTouched(true);
                }}
              />
              {option.label}
            </label>
          ))}
        </div>
      </fieldset>
      {mutation.isError ? <ErrorState problem={toProblem(mutation.error)} /> : null}
      <Button type="submit" size="sm" loading={mutation.isPending} className="self-start">
        Guardar pagador
      </Button>
    </form>
  );
}
