import { describe, expect, it } from 'vitest';
import { toUpdatePlanBody, type PlanFormInput } from './adminPlanSchemas';

const VALID: PlanFormInput = { name: 'Professional', price: '1500,00', maxCategories: '3', maxAreas: '', rankingBoost: '10', hasBadge: true, active: true };

describe('toUpdatePlanBody', () => {
  it('converte meticais em centavos com moeda MZN e vazio em null', () => {
    const result = toUpdatePlanBody(VALID);
    expect(result).toEqual({
      ok: true,
      body: { name: 'Professional', price: { amountCents: 150000, currency: 'MZN' }, maxCategories: 3, maxAreas: null, rankingBoost: 10, hasBadge: true, active: true },
    });
  });

  it('bloqueia preço abaixo de 10 MT', () => {
    const result = toUpdatePlanBody({ ...VALID, price: '9,99' });
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.errors.price).toBe('O preço mínimo é 10 MT.');
  });

  it('rejeita o ponto de milhares com uma mensagem de preço inválido (nunca adivinha)', () => {
    const result = toUpdatePlanBody({ ...VALID, price: '1.500,00' });
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.errors.price).toMatch(/preço válido/);
  });

  it('aceita exatamente 10 MT', () => {
    expect(toUpdatePlanBody({ ...VALID, price: '10' }).ok).toBe(true);
  });

  it('rejeita limites 0 ou não inteiros e reforço fora de 0–100', () => {
    for (const patch of [{ maxCategories: '0' }, { maxAreas: '1,5' }, { rankingBoost: '101' }, { rankingBoost: '-1' }, { name: '  ' }, { price: 'abc' }]) {
      expect(toUpdatePlanBody({ ...VALID, ...patch }).ok).toBe(false);
    }
  });

  it('aceita reforço 0 e 100', () => {
    expect(toUpdatePlanBody({ ...VALID, rankingBoost: '0' }).ok).toBe(true);
    expect(toUpdatePlanBody({ ...VALID, rankingBoost: '100' }).ok).toBe(true);
  });
});
