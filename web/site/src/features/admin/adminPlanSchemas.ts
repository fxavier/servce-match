import { z } from 'zod';
import { MARKET_CURRENCY } from '../../lib/locale';
import { meticaisToCents } from '../../lib/money';
import type { UpdateSubscriptionPlan } from '../../services/types';

/** Mínimo de preço de um plano: 10 MT = 1000 centavos (ADR-0019 D9). */
export const MIN_PLAN_PRICE_CENTS = 1000;

/** Campo de limite em branco = ilimitado (`null`); senão inteiro >= 1. */
function limitField(label: string) {
  return z
    .string()
    .trim()
    .refine((value) => value === '' || /^[1-9]\d*$/.test(value), `${label}: deixe em branco para ilimitado ou indique um inteiro a partir de 1.`)
    .transform((value) => (value === '' ? null : Number(value)));
}

/**
 * Validação de conveniência — o servidor é a autoridade (400/403). A moeda
 * não é um campo: é sempre MZN. O preço entra em meticais e sai em centavos.
 */
export const planFormSchema = z.object({
  name: z.string().trim().min(1, 'Indique o nome do plano.').max(120, 'O nome tem no máximo 120 caracteres.'),
  price: z
    .string()
    .transform((value, ctx) => {
      const cents = meticaisToCents(value);
      if (cents === undefined) {
        ctx.addIssue({ code: 'custom', message: 'Indique um preço válido, por exemplo 1500,00.' });
        return z.NEVER;
      }
      if (cents < MIN_PLAN_PRICE_CENTS) {
        ctx.addIssue({ code: 'custom', message: 'O preço mínimo é 10 MT.' });
        return z.NEVER;
      }
      return cents;
    }),
  maxCategories: limitField('Categorias'),
  maxAreas: limitField('Distritos'),
  rankingBoost: z
    .string()
    .trim()
    .refine((value) => /^\d{1,3}$/.test(value) && Number(value) <= 100, 'O reforço de ranking tem de estar entre 0 e 100.')
    .transform(Number),
  hasBadge: z.boolean(),
  active: z.boolean(),
});

export type PlanFormInput = z.input<typeof planFormSchema>;

export type PlanFormResult =
  | { ok: true; body: UpdateSubscriptionPlan }
  | { ok: false; errors: Partial<Record<keyof PlanFormInput, string>> };

export function toUpdatePlanBody(values: PlanFormInput): PlanFormResult {
  const parsed = planFormSchema.safeParse(values);
  if (!parsed.success) {
    const errors: Partial<Record<keyof PlanFormInput, string>> = {};
    for (const issue of parsed.error.issues) {
      const key = issue.path[0] as keyof PlanFormInput;
      errors[key] ??= issue.message;
    }
    return { ok: false, errors };
  }
  const { price, ...rest } = parsed.data;
  return { ok: true, body: { ...rest, price: { amountCents: price, currency: MARKET_CURRENCY } } };
}
