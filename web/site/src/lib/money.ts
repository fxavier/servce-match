import type { Money } from '../services/types';
import { MARKET_LOCALE } from './locale';

const formatterCache = new Map<string, Intl.NumberFormat>();

function formatterFor(currency: string): Intl.NumberFormat {
  let formatter = formatterCache.get(currency);
  if (!formatter) {
    formatter = new Intl.NumberFormat(MARKET_LOCALE, { style: 'currency', currency });
    formatterCache.set(currency, formatter);
  }
  return formatter;
}

/**
 * Formata dinheiro a partir de `amountCents` (inteiro) + `currency`
 * (CLAUDE.md §5). A única operação em vírgula flutuante é esta divisão por
 * 100 para *apresentação*; nunca se soma, subtrai ou compara dinheiro em
 * `number` — isso faz-se sempre sobre os centavos inteiros.
 */
export function formatMoney(money: Money): string {
  return formatterFor(money.currency).format(money.amountCents / 100);
}

/**
 * Converte um valor introduzido em meticais para centavos inteiros. pt-MZ agrupa
 * milhares com espaço e usa vírgula decimal; aceita-se também um único ponto
 * final com 1–2 dígitos como decimal ("1500.50"). Qualquer outro ponto
 * ("1.500,00", "1.500.000") é rejeitado em vez de adivinhado (erro 100x).
 */
export function meticaisToCents(input: string): number | undefined {
  const compact = input.replace(/\s/gu, '').replace(/MTn|MT/gi, '');
  const normalized = compact.includes(',') ? compact.replace(',', '.') : compact;
  if (compact.includes(',') && compact.includes('.')) return undefined;
  if (!/^\d+(\.\d{1,2})?$/.test(normalized)) return undefined;
  const [whole, fraction = ''] = normalized.split('.');
  const cents = Number(whole) * 100 + Number(fraction.padEnd(2, '0'));
  return Number.isSafeInteger(cents) ? cents : undefined;
}

/** Formata centavos como meticais para reintroduzir num input mascarado (ex. `3990` -> "39,90"). */
export function centsToMeticaisInput(cents: number): string {
  return (cents / 100).toFixed(2).replace('.', ',');
}
