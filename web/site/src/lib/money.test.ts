import { describe, expect, it } from 'vitest';
import { centsToMeticaisInput, formatMoney, meticaisToCents } from './money';

// `Intl.NumberFormat('pt-MZ', { style: 'currency' })` usa espaços insecáveis
// (U+00A0 / U+202F). Normalizamos qualquer espaço para " " antes de comparar.
function normalizeSpaces(value: string): string {
  return value.replace(/\s/gu, ' ');
}

describe('formatMoney', () => {
  it('formata centavos em meticais pt-MZ', () => {
    expect(normalizeSpaces(formatMoney({ amountCents: 50000, currency: 'MZN' }))).toBe('500,00 MTn');
    expect(normalizeSpaces(formatMoney({ amountCents: 120000, currency: 'MZN' }))).toBe('1200,00 MTn');
    expect(normalizeSpaces(formatMoney({ amountCents: 1234550, currency: 'MZN' }))).toBe('12 345,50 MTn');
  });

  it('nunca faz aritmética de vírgula flutuante sobre o valor — só divide para apresentar', () => {
    expect(normalizeSpaces(formatMoney({ amountCents: 1, currency: 'MZN' }))).toBe('0,01 MTn');
  });
});

describe('meticaisToCents', () => {
  it('aceita espaço (também insecável) como agrupamento e vírgula decimal', () => {
    expect(meticaisToCents('39,90')).toBe(3990);
    expect(meticaisToCents('100')).toBe(10000);
    expect(meticaisToCents('1 500,00')).toBe(150000);
    expect(meticaisToCents('1\u00a0500,00')).toBe(150000);
    expect(meticaisToCents('1 200,50')).toBe(120050);
    expect(meticaisToCents('1500,5')).toBe(150050);
    expect(meticaisToCents('1500 MT')).toBe(150000);
    expect(meticaisToCents('1500,00 MTn')).toBe(150000);
  });

  it('aceita um único ponto final seguido de 1–2 dígitos como decimal', () => {
    expect(meticaisToCents('1500.00')).toBe(150000);
    expect(meticaisToCents('1500.5')).toBe(150050);
  });

  it('rejeita (em vez de adivinhar) qualquer outro uso do ponto', () => {
    expect(meticaisToCents('1.500,00')).toBeUndefined();
    expect(meticaisToCents('1.500.000')).toBeUndefined();
    expect(meticaisToCents('1.500')).toBeUndefined();
  });

  it('devolve undefined para texto inválido ou vazio', () => {
    expect(meticaisToCents('')).toBeUndefined();
    expect(meticaisToCents('abc')).toBeUndefined();
    expect(meticaisToCents('12,999')).toBeUndefined();
  });
});

describe('centsToMeticaisInput', () => {
  it('formata centavos de volta para o formato de input', () => {
    expect(centsToMeticaisInput(3990)).toBe('39,90');
    expect(centsToMeticaisInput(100)).toBe('1,00');
  });
});
