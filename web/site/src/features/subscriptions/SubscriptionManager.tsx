import { useState, type FormEvent } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { Badge } from '../../components/ui/Badge';
import { Button } from '../../components/ui/Button';
import { ErrorState } from '../../components/ui/ErrorState';
import { formatDate } from '../../lib/dates';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { PaymentWallet, Subscription } from '../../services/types';
import { PAYER_NUMBER_PATTERN, toMsisdn, walletForDigits, walletLabel } from './payer';
import { ConfirmOnPhone, ExpiredNotice, RejectedNotice } from './PushCheckout';
import { PayerFields, type PayerValue } from './PayerFields';
import { ConflictNotice } from './ConflictNotice';
import { gatedProps, useConflictCooldown } from './useConflictCooldown';
import { SUBSCRIPTION_QUERY_KEY, phaseFor, usePayNow, type PushPhase } from './pushFlow';

const STATUS_LABEL: Record<string, string> = {
  PENDING: 'Pendente',
  ACTIVE: 'Ativa',
  PAST_DUE: 'Pagamento em atraso',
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

  const gate = useConflictCooldown();
  const payNow = usePayNow((outcome) => setPhase(phaseFor(outcome)), (error) => gate.capture(error, 'payNow'));
  const requestPayNow = () => {
    gate.clear();
    payNow.mutate();
  };

  const renewalMutation = useMutation({
    mutationFn: () => (subscription.cancelAtPeriodEnd ? services.subscriptions.withdrawNonRenewal() : services.subscriptions.declareNonRenewal()),
    onSuccess: (updated) => queryClient.setQueryData(SUBSCRIPTION_QUERY_KEY, updated),
  });

  const graceEnded = subscription.status === 'PAST_DUE' && !!subscription.graceEndsAt && Date.parse(subscription.graceEndsAt) <= Date.now();
  const canPayNow = (subscription.status === 'PAST_DUE' || subscription.status === 'PENDING') && !graceEnded && phase.kind !== 'waiting' && !checkoutInFlight;
  const terminal = subscription.status === 'CANCELLED';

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
        graceEnded ? (
          <p className="text-body text-foreground">
            Pagamento em atraso. O prazo de graça terminou em {formatDate(subscription.graceEndsAt)}. A subscrição vai ser cancelada; poderá subscrever de novo a seguir.
          </p>
        ) : (
          <p className="text-body text-foreground">Pagamento em atraso. Prazo de graça até {formatDate(subscription.graceEndsAt)}.</p>
        )
      ) : null}

      {subscription.payer ? (
        <p className="text-body text-muted">
          Pagador: {subscription.payer.maskedMsisdn} ({walletLabel(subscription.payer.wallet)})
        </p>
      ) : null}

      {subscription.cancelAtPeriodEnd ? <p className="text-body text-muted">Não será renovada no fim do período atual.</p> : null}

      {canPayNow ? (
        <Button type="button" loading={payNow.isPending} {...gatedProps(gate, requestPayNow)} className={gate.blocked ? 'self-start cursor-not-allowed opacity-50' : 'self-start'}>
          Pagar agora
        </Button>
      ) : null}
      {phase.kind === 'waiting' ? <ConfirmOnPhone phase={phase} onExpired={() => setPhase({ kind: 'expired' })} /> : null}
      {phase.kind === 'expired' ? <ExpiredNotice onRetry={requestPayNow} pending={payNow.isPending} gate={gate} /> : null}
      {phase.kind === 'rejected' ? <RejectedNotice maskedMsisdn={phase.maskedMsisdn} onRetry={requestPayNow} pending={payNow.isPending} gate={gate} /> : null}
      <ConflictNotice gate={gate} />
      {payNow.isError && toProblem(payNow.error).status !== 409 ? <ErrorState problem={toProblem(payNow.error)} /> : null}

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
  const [payer, setPayer] = useState<PayerValue>({ digits: '', wallet: undefined });
  const [error, setError] = useState<string | undefined>(undefined);

  const mutation = useMutation({
    mutationFn: (input: { digits: string; wallet: PaymentWallet }) =>
      services.subscriptions.changePayer({ payerMsisdn: toMsisdn(input.digits), wallet: input.wallet }),
    onSuccess: (updated) => {
      queryClient.setQueryData(SUBSCRIPTION_QUERY_KEY, updated);
      onDone();
    },
    onSettled: () => setPayer((previous) => ({ ...previous, digits: '' })),
  });

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const chosen = payer.wallet ?? walletForDigits(payer.digits);
    if (!PAYER_NUMBER_PATTERN.test(payer.digits) || !chosen) {
      setError('Introduza os 9 dígitos do número e escolha a carteira.');
      return;
    }
    mutation.mutate({ digits: payer.digits, wallet: chosen });
  }

  return (
    <form onSubmit={handleSubmit} noValidate className="flex flex-col gap-4 border-t border-line pt-4">
      <PayerFields
        id="new-payer"
        numberLabel="Novo número pagador"
        value={payer}
        onChange={(next) => {
          setError(undefined);
          setPayer(next);
        }}
        error={error}
      />
      {mutation.isError ? <ErrorState problem={toProblem(mutation.error)} /> : null}
      <Button type="submit" size="sm" loading={mutation.isPending} className="self-start">
        Guardar pagador
      </Button>
    </form>
  );
}
