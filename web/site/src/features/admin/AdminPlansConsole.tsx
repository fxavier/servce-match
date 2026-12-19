import { useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Badge } from '../../components/ui/Badge';
import { Button } from '../../components/ui/Button';
import { EmptyState } from '../../components/ui/EmptyState';
import { ErrorState } from '../../components/ui/ErrorState';
import { Field } from '../../components/ui/Field';
import { Input } from '../../components/ui/Input';
import { SkeletonText } from '../../components/ui/Skeleton';
import { MARKET_CURRENCY } from '../../lib/locale';
import { centsToMeticaisInput, formatMoney } from '../../lib/money';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { SubscriptionPlan } from '../../services/types';
import { toUpdatePlanBody, type PlanFormInput } from './adminPlanSchemas';

const PLANS_KEY = ['admin', 'subscription-plans'] as const;

function limitText(limit: number | null | undefined): string {
  return limit === null || limit === undefined ? 'ilimitado' : String(limit);
}

function initialValues(plan: SubscriptionPlan): PlanFormInput {
  return {
    name: plan.name,
    price: centsToMeticaisInput(plan.price.amountCents),
    maxCategories: plan.maxCategories === null || plan.maxCategories === undefined ? '' : String(plan.maxCategories),
    maxAreas: plan.maxAreas === null || plan.maxAreas === undefined ? '' : String(plan.maxAreas),
    rankingBoost: String(plan.rankingBoost),
    hasBadge: Boolean(plan.hasBadge),
    active: plan.active,
  };
}

/** Consola de planos de subscrição (ADR-0019): lista todos, edita um de cada vez. */
export function AdminPlansConsole() {
  const [editingCode, setEditingCode] = useState<string | undefined>(undefined);
  const plansQuery = useQuery({ queryKey: PLANS_KEY, queryFn: () => services.admin.listAllPlans() });

  if (plansQuery.isLoading) return <SkeletonText lines={4} />;
  if (plansQuery.error) return <ErrorState problem={toProblem(plansQuery.error)} onRetry={() => void plansQuery.refetch()} />;

  const plans = plansQuery.data ?? [];
  if (plans.length === 0) return <EmptyState title="Sem planos" description="Ainda não há planos de subscrição configurados." />;

  return (
    <ul className="flex flex-col gap-4">
      {plans.map((plan) => (
        <li key={plan.id} className="surface-card p-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-card-title font-display font-semibold text-foreground">{plan.name}</p>
              <p className="mt-1 text-caption text-muted">
                {plan.code} · {formatMoney(plan.price)}/mês · categorias: {limitText(plan.maxCategories)} · distritos: {limitText(plan.maxAreas)} · reforço{' '}
                {plan.rankingBoost}
              </p>
            </div>
            <div className="flex items-center gap-3">
              {plan.active ? null : <Badge tone="neutral">Inativo</Badge>}
              <Button type="button" variant="outline" size="sm" onClick={() => setEditingCode(editingCode === plan.code ? undefined : plan.code)} aria-expanded={editingCode === plan.code}>
                Editar
              </Button>
            </div>
          </div>
          {editingCode === plan.code ? <PlanForm plan={plan} /> : null}
        </li>
      ))}
    </ul>
  );
}

function PlanForm({ plan }: { plan: SubscriptionPlan }) {
  const queryClient = useQueryClient();
  const [values, setValues] = useState<PlanFormInput>(() => initialValues(plan));
  const [errors, setErrors] = useState<Partial<Record<keyof PlanFormInput, string>>>({});
  const [saved, setSaved] = useState(false);
  const id = `plan-${plan.code}`;

  const mutation = useMutation({
    mutationFn: (body: Parameters<typeof services.admin.updatePlan>[1]) => services.admin.updatePlan(plan.code, body),
    onSuccess: () => {
      setSaved(true);
      void queryClient.invalidateQueries({ queryKey: PLANS_KEY });
      void queryClient.invalidateQueries({ queryKey: ['subscription-plans'] });
    },
  });

  function set<K extends keyof PlanFormInput>(key: K, value: PlanFormInput[K]) {
    setSaved(false);
    setValues((previous) => ({ ...previous, [key]: value }));
  }

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSaved(false);
    const result = toUpdatePlanBody(values);
    if (!result.ok) {
      setErrors(result.errors);
      return;
    }
    setErrors({});
    mutation.mutate(result.body);
  }

  return (
    <form onSubmit={handleSubmit} noValidate className="mt-5 grid gap-4 border-t border-line pt-5 sm:grid-cols-2">
      <Field id={`${id}-name`} label="Nome" required error={errors.name}>
        <Input id={`${id}-name`} value={values.name} onChange={(e) => set('name', e.target.value)} invalid={Boolean(errors.name)} maxLength={120} />
      </Field>

      <div>
        <Field id={`${id}-price`} label="Preço mensal (MT)" required error={errors.price}>
          <Input id={`${id}-price`} inputMode="decimal" value={values.price} onChange={(e) => set('price', e.target.value)} invalid={Boolean(errors.price)} />
        </Field>
        <p className="mt-1 text-caption text-muted">
          Moeda: <span className="font-mono">{MARKET_CURRENCY}</span>
        </p>
        <p className="mt-1 text-caption text-muted">Alterar o preço só se aplica a novas subscrições</p>
      </div>

      <Field id={`${id}-cats`} label="Máximo de categorias" hint="Em branco = ilimitado." error={errors.maxCategories}>
        <Input id={`${id}-cats`} inputMode="numeric" value={values.maxCategories} onChange={(e) => set('maxCategories', e.target.value)} invalid={Boolean(errors.maxCategories)} />
      </Field>
      <Field id={`${id}-areas`} label="Máximo de distritos" hint="Em branco = ilimitado." error={errors.maxAreas}>
        <Input id={`${id}-areas`} inputMode="numeric" value={values.maxAreas} onChange={(e) => set('maxAreas', e.target.value)} invalid={Boolean(errors.maxAreas)} />
      </Field>
      <p className="text-caption text-muted sm:col-span-2">Aplica-se de imediato; quem já excede mantém o que tem</p>

      <Field id={`${id}-boost`} label="Reforço de ranking (0–100)" required error={errors.rankingBoost}>
        <Input id={`${id}-boost`} inputMode="numeric" value={values.rankingBoost} onChange={(e) => set('rankingBoost', e.target.value)} invalid={Boolean(errors.rankingBoost)} />
      </Field>

      <div className="flex flex-col justify-center gap-2">
        <label htmlFor={`${id}-badge`} className="flex min-h-11 items-center gap-2 text-body text-foreground">
          <input id={`${id}-badge`} type="checkbox" checked={values.hasBadge} onChange={(e) => set('hasBadge', e.target.checked)} />
          Selo premium
        </label>
        <label htmlFor={`${id}-active`} className="flex min-h-11 items-center gap-2 text-body text-foreground">
          <input id={`${id}-active`} type="checkbox" checked={values.active} onChange={(e) => set('active', e.target.checked)} />
          Plano ativo
        </label>
      </div>

      {mutation.isError ? (
        <div className="sm:col-span-2">
          <ErrorState problem={toProblem(mutation.error)} />
        </div>
      ) : null}

      <div className="flex items-center gap-4 sm:col-span-2">
        <Button type="submit" loading={mutation.isPending}>
          Guardar plano
        </Button>
        {saved ? (
          <p role="status" className="text-caption text-success">
            Plano guardado.
          </p>
        ) : null}
      </div>
    </form>
  );
}
