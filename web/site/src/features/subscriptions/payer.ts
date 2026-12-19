import type { PaymentWallet } from '../../services/types';

/** Prefixo nacional; o utilizador escreve só os 9 dígitos (ADR-0018 D5). */
export const COUNTRY_PREFIX = '+258';

/**
 * Feedback imediato apenas — o servidor é a autoridade sobre o número
 * (rejeita com 400). Telemóveis moçambicanos: 8[2-7] + 7 dígitos.
 */
export const PAYER_NUMBER_PATTERN = /^8[2-7][0-9]{7}$/;

/** Só estas três carteiras (ledger D22): iMali fica de fora. */
export const WALLET_OPTIONS: readonly { value: PaymentWallet; label: string }[] = [
  { value: 'MPESA', label: 'M-Pesa' },
  { value: 'EMOLA', label: 'e-Mola' },
  { value: 'MKESH', label: 'mKesh' },
];

const WALLET_BY_PREFIX: Record<string, PaymentWallet> = {
  '84': 'MPESA',
  '85': 'MPESA',
  '86': 'EMOLA',
  '87': 'EMOLA',
  '82': 'MKESH',
  '83': 'MKESH',
};

/** Sugestão pelo prefixo; o utilizador pode mudar (portabilidade de número — D5). */
export function walletForDigits(digits: string): PaymentWallet | undefined {
  return WALLET_BY_PREFIX[digits.slice(0, 2)];
}

export function onlyDigits(input: string): string {
  return input.replace(/\D/g, '').slice(0, 9);
}

export function toMsisdn(digits: string): string {
  return `${COUNTRY_PREFIX}${digits}`;
}

export function walletLabel(wallet: PaymentWallet): string {
  return WALLET_OPTIONS.find((option) => option.value === wallet)?.label ?? wallet;
}
