import { describe, expect, it } from 'vitest';
import { stepAddressSchema, stepCategorySchema, stepDetailsSchema } from './wizardSchemas';

describe('stepCategorySchema — validação Zod do passo 1', () => {
  it('rejeita categoria vazia', () => {
    const result = stepCategorySchema.safeParse({ categoryId: '' });
    expect(result.success).toBe(false);
  });

  it('aceita uma categoria escolhida', () => {
    const result = stepCategorySchema.safeParse({ categoryId: 'e659b54f-0c22-4374-ad36-52a1ab62cf74' });
    expect(result.success).toBe(true);
  });
});

describe('stepDetailsSchema — validação Zod do passo 2', () => {
  it('rejeita título demasiado curto', () => {
    const result = stepDetailsSchema.safeParse({ title: 'Ab', urgency: 'NORMAL' });
    expect(result.success).toBe(false);
  });

  it('aceita um título e urgência válidos, descrição/disponibilidade opcionais', () => {
    const result = stepDetailsSchema.safeParse({ title: 'Fuga de água na cozinha', urgency: 'HIGH' });
    expect(result.success).toBe(true);
  });
});

describe('stepAddressSchema — validação Zod do passo 3', () => {
  const valid = { line1: 'Av. Julius Nyerere, 120', city: 'Maputo', provinceCode: 'MZ-MPM', regionCode: 'MOZ.011.001' };

  it('aceita morada com distrito e província', () => {
    expect(stepAddressSchema.safeParse(valid).success).toBe(true);
  });

  it('rejeita distrito em falta com a mensagem do distrito', () => {
    const result = stepAddressSchema.safeParse({ ...valid, regionCode: '' });
    expect(result.success).toBe(false);
    if (!result.success) expect(result.error.issues[0]?.message).toBe('Escolha o distrito.');
  });

  it('só tem os campos de morada de Moçambique (sem código postal)', () => {
    expect(Object.keys(stepAddressSchema.shape).sort()).toEqual(['city', 'line1', 'line2', 'provinceCode', 'regionCode']);
  });

  it('o ponto de referência é opcional', () => {
    expect(stepAddressSchema.safeParse({ ...valid, line2: 'Junto à farmácia' }).success).toBe(true);
  });
});
