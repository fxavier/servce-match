import { useState, type FormEvent } from 'react';
import { useInfiniteQuery, useMutation, useQueryClient, type InfiniteData } from '@tanstack/react-query';
import { Badge } from '../../components/ui/Badge';
import { Button } from '../../components/ui/Button';
import { Dialog } from '../../components/ui/Dialog';
import { EmptyState } from '../../components/ui/EmptyState';
import { ErrorState } from '../../components/ui/ErrorState';
import { Field } from '../../components/ui/Field';
import { SkeletonText } from '../../components/ui/Skeleton';
import { Textarea } from '../../components/ui/Textarea';
import { flattenPages, getNextCursorParam } from '../../lib/cursor';
import { formatDateTime } from '../../lib/dates';
import { formatMoney } from '../../lib/money';
import { isValidationProblem, toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { AdminPayment, AdminPaymentPage, PaymentReviewOutcome, ProblemDetails } from '../../services/types';
import { NOTE_MAX_LENGTH, OUTCOME_LABELS, outcomeLabel, reasonLabel, statusLabel } from './paymentReviewLabels';

const PAYMENTS_KEY = ['admin', 'payments', 'manual-review'] as const;
const PAGE_SIZE = 20;

type PaymentsCache = InfiniteData<AdminPaymentPage, string | undefined>;

/**
 * Fila de pagamentos marcados para revisão manual (ADR-0018 D16, issue #22).
 * Resolver regista a decisão do administrador; NÃO altera a subscrição e o
 * reembolso, quando existe, é feito fora da aplicação. O servidor é a autoridade.
 */
export function AdminPaymentReviewsConsole() {
  const queryClient = useQueryClient();
  const [showResolved, setShowResolved] = useState(false);
  const [resolving, setResolving] = useState<AdminPayment | undefined>(undefined);
  const [notice, setNotice] = useState<string | undefined>(undefined);

  const query = useInfiniteQuery({
    queryKey: PAYMENTS_KEY,
    queryFn: ({ pageParam }) => services.admin.listPayments({ requiresManualReview: true, limit: PAGE_SIZE, cursor: pageParam }),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: getNextCursorParam,
  });

  if (query.isLoading) return <SkeletonText lines={5} />;
  if (query.error && !query.data) return <ErrorState problem={toProblem(query.error)} onRetry={() => void query.refetch()} />;

  const all = flattenPages(query.data?.pages);
  const rows = showResolved ? all : all.filter((payment) => !payment.resolution);

  function handleResolved(updated: AdminPayment) {
    queryClient.setQueryData<PaymentsCache>(PAYMENTS_KEY, (previous) =>
      previous
        ? { ...previous, pages: previous.pages.map((page) => ({ ...page, items: page.items.map((item) => (item.id === updated.id ? updated : item)) })) }
        : previous,
    );
    setResolving(undefined);
    setNotice('Revisão resolvida.');
  }

  function handleConflict() {
    setResolving(undefined);
    setNotice('Este pagamento já foi resolvido ou deixou de estar marcado para revisão. A lista foi atualizada.');
    void query.refetch();
  }

  return (
    <div>
      <label className="flex min-h-11 items-center gap-2 text-body text-foreground">
        <input type="checkbox" checked={showResolved} onChange={(e) => setShowResolved(e.target.checked)} />
        Incluir já resolvidos
      </label>

      {notice ? (
        <p role="status" className="mt-3 rounded-md border border-line bg-surface-2 px-4 py-3 text-body text-foreground">
          {notice}
        </p>
      ) : null}

      {query.error ? (
        <div className="mt-4">
          <ErrorState problem={toProblem(query.error)} onRetry={() => void query.refetch()} />
        </div>
      ) : null}

      {rows.length === 0 && !query.hasNextPage ? (
        <div className="mt-4">
          <EmptyState title="Sem pagamentos em revisão" description="Não há pagamentos marcados para revisão manual neste momento." />
        </div>
      ) : (
        <div className="mt-4 overflow-x-auto">
          <table className="w-full min-w-[56rem] border-collapse text-left text-body">
            <caption className="sr-only">Pagamentos marcados para revisão manual</caption>
            <thead>
              <tr className="border-b border-line text-caption text-muted">
                <th scope="col" className="py-2 pr-3 font-medium">Data</th>
                <th scope="col" className="py-2 pr-3 font-medium">Montante</th>
                <th scope="col" className="py-2 pr-3 font-medium">Estado</th>
                <th scope="col" className="py-2 pr-3 font-medium">Motivo</th>
                <th scope="col" className="py-2 pr-3 font-medium">Pagador</th>
                <th scope="col" className="py-2 pr-3 font-medium">Resolução</th>
                <th scope="col" className="py-2 font-medium">
                  <span className="sr-only">Ações</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {rows.map((payment) => (
                <tr key={payment.id} className="border-b border-line align-top">
                  <td className="py-3 pr-3">{formatDateTime(payment.createdAt)}</td>
                  <td className="py-3 pr-3">{formatMoney(payment.amount)}</td>
                  <td className="py-3 pr-3">{statusLabel(payment.status)}</td>
                  <td className="py-3 pr-3">{reasonLabel(payment.reviewReason)}</td>
                  <td className="py-3 pr-3 font-mono">{payment.payer ? `${payment.payer.maskedMsisdn} · ${payment.payer.wallet}` : '—'}</td>
                  <td className="py-3 pr-3">
                    {payment.resolution ? (
                      <div>
                        <Badge tone="success">{outcomeLabel(payment.resolution.outcome)}</Badge>
                        <p className="mt-1 text-caption text-muted">{formatDateTime(payment.resolution.reviewedAt)}</p>
                        <p className="mt-1 text-caption text-muted">{payment.resolution.note}</p>
                      </div>
                    ) : (
                      <Badge tone="warning">Por resolver</Badge>
                    )}
                  </td>
                  <td className="py-3">
                    {payment.resolution ? null : (
                      <Button type="button" variant="outline" size="sm" onClick={() => { setNotice(undefined); setResolving(payment); }}>
                        Resolver<span className="sr-only"> pagamento de {formatMoney(payment.amount)} de {formatDateTime(payment.createdAt)}</span>
                      </Button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {query.hasNextPage ? (
        <div className="mt-4">
          <Button type="button" variant="outline" loading={query.isFetchingNextPage} onClick={() => void query.fetchNextPage()}>
            Carregar mais
          </Button>
        </div>
      ) : null}

      {resolving ? (
        <ResolveDialog payment={resolving} onClose={() => setResolving(undefined)} onResolved={handleResolved} onConflict={handleConflict} />
      ) : null}
    </div>
  );
}

interface ResolveDialogProps {
  payment: AdminPayment;
  onClose: () => void;
  onResolved: (payment: AdminPayment) => void;
  onConflict: () => void;
}

function ResolveDialog({ payment, onClose, onResolved, onConflict }: ResolveDialogProps) {
  const [outcome, setOutcome] = useState<PaymentReviewOutcome>('NO_ACTION_NEEDED');
  const [note, setNote] = useState('');
  const [problem, setProblem] = useState<ProblemDetails | undefined>(undefined);
  const [showEmpty, setShowEmpty] = useState(false);
  // Uma chave por tentativa: repete-se num retry de rede com o mesmo corpo e
  // renova-se quando o corpo muda (novo pedido lógico).
  const [idempotencyKey, setIdempotencyKey] = useState(() => crypto.randomUUID());

  const trimmed = note.trim();
  const noteError = showEmpty && trimmed.length === 0 ? 'Indica a justificação da resolução.' : undefined;

  const mutation = useMutation({
    mutationFn: () => services.admin.resolvePaymentReview(payment.id, { outcome, note: trimmed }, idempotencyKey),
    onSuccess: onResolved,
    onError: (error) => {
      const p = toProblem(error);
      if (p.status === 409) {
        onConflict();
        return;
      }
      setProblem(p);
    },
  });

  function edit(apply: () => void) {
    apply();
    setProblem(undefined);
    setIdempotencyKey(crypto.randomUUID());
  }

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (trimmed.length === 0 || trimmed.length > NOTE_MAX_LENGTH) {
      setShowEmpty(true);
      return;
    }
    setProblem(undefined);
    mutation.mutate();
  }

  const id = `resolve-${payment.id}`;
  const fieldErrors = problem && (isValidationProblem(problem) || problem.status === 400) ? (problem.errors ?? []) : [];

  return (
    <Dialog
      open
      onClose={onClose}
      title="Resolver revisão de pagamento"
      description={`${formatMoney(payment.amount)} · ${reasonLabel(payment.reviewReason)}`}
      className="max-w-lg"
    >
      <form onSubmit={handleSubmit} noValidate className="flex flex-col gap-4">
        <p className="rounded-md border border-line bg-surface-2 px-3 py-2 text-caption text-muted">
          Resolver regista a decisão e não altera a subscrição. Os reembolsos fazem-se fora da aplicação (ADR-0018 D16).
        </p>

        <fieldset className="flex flex-col gap-1">
          <legend className="text-sm font-medium text-foreground">Resultado</legend>
          {(Object.keys(OUTCOME_LABELS) as PaymentReviewOutcome[]).map((value) => (
            <label key={value} htmlFor={`${id}-${value}`} className="flex min-h-11 items-center gap-2 text-body text-foreground">
              <input
                id={`${id}-${value}`}
                type="radio"
                name={`${id}-outcome`}
                value={value}
                checked={outcome === value}
                onChange={() => edit(() => setOutcome(value))}
              />
              {OUTCOME_LABELS[value]}
            </label>
          ))}
        </fieldset>

        <Field id={`${id}-note`} label="Justificação" required error={noteError} hint="Não incluas dados pessoais do pagador.">
          <Textarea
            id={`${id}-note`}
            value={note}
            maxLength={NOTE_MAX_LENGTH}
            invalid={Boolean(noteError)}
            onChange={(e) => edit(() => setNote(e.target.value))}
          />
        </Field>
        <p className="-mt-2 text-right font-mono text-caption text-muted" aria-live="polite">
          {note.length}/{NOTE_MAX_LENGTH}
        </p>

        {problem ? (
          <div role="alert" className="rounded-md border border-orange-500/30 bg-orange-500/5 px-3 py-2 text-body text-foreground">
            <p className="font-medium">{problem.title}</p>
            {problem.detail ? <p className="text-muted">{problem.detail}</p> : null}
            {fieldErrors.length > 0 ? (
              <ul className="mt-1 list-disc pl-5 text-caption">
                {fieldErrors.map((entry, index) => (
                  <li key={`${entry.field ?? ''}-${index}`}>
                    {entry.field ? `${entry.field}: ` : ''}
                    {entry.message}
                  </li>
                ))}
              </ul>
            ) : null}
          </div>
        ) : null}

        <div className="flex justify-end gap-3">
          <Button type="button" variant="outline" onClick={onClose}>
            Cancelar
          </Button>
          <Button type="submit" loading={mutation.isPending}>
            Resolver
          </Button>
        </div>
      </form>
    </Dialog>
  );
}
