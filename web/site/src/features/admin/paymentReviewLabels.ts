import type { PaymentReviewOutcome, PaymentReviewReason, PaymentStatus } from '../../services/types';

/** Rótulos pt-PT do motivo de revisão. Valores novos do servidor caem no texto genérico (o enum é aberto). */
const REASON_LABELS: Record<PaymentReviewReason, string> = {
  AMOUNT_MISMATCH: 'Montante diferente do preço acordado',
  DUPLICATE_PAYMENT: 'Pagamento duplicado no mesmo ciclo',
  PAID_AFTER_TERMINAL: 'Pago depois de a subscrição terminar',
  CYCLE_MISMATCH: 'Não corresponde ao ciclo da subscrição',
  SUBSCRIPTION_DELETED: 'Subscrição entretanto apagada',
  STUCK_LIVE_PUSH: 'Pedido de pagamento preso sem resultado',
};

const STATUS_LABELS: Record<PaymentStatus, string> = {
  SUBMITTING: 'A enviar',
  PENDING: 'Pendente',
  SUCCEEDED: 'Concluído',
  FAILED: 'Falhado',
  EXPIRED: 'Expirado',
  REFUNDED: 'Reembolsado',
};

export const OUTCOME_LABELS: Record<PaymentReviewOutcome, string> = {
  REFUNDED_EXTERNALLY: 'Reembolsado fora da aplicação',
  NO_ACTION_NEEDED: 'Revisto, sem ação necessária',
};

export function reasonLabel(reason: string | null | undefined): string {
  if (!reason) return 'Motivo não registado';
  return (REASON_LABELS as Record<string, string>)[reason] ?? 'Outro motivo';
}

export function statusLabel(status: string): string {
  return (STATUS_LABELS as Record<string, string>)[status] ?? status;
}

export function outcomeLabel(outcome: string): string {
  return (OUTCOME_LABELS as Record<string, string>)[outcome] ?? outcome;
}

export const NOTE_MAX_LENGTH = 2000;
