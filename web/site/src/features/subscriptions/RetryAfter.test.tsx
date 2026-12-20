import { act, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, methodOf, urlOf } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import type { Subscription, SubscriptionPlan } from '../../services/types';
import { PushCheckout } from './PushCheckout';
import { SubscriptionManager } from './SubscriptionManager';

const PLAN: SubscriptionPlan = {
  id: '11111111-1111-4111-8111-111111111111',
  code: 'professional',
  name: 'Professional',
  price: { amountCents: 150000, currency: 'MZN' },
  interval: 'MONTHLY',
  maxCategories: 3,
  maxAreas: 5,
  rankingBoost: 10,
  hasBadge: true,
  active: true,
};
const PENDING: Subscription = {
  id: 's-1',
  providerId: 'p-1',
  planId: PLAN.id,
  status: 'PENDING',
  cancelAtPeriodEnd: false,
  payer: { maskedMsisdn: '+258 84 ••• ••12', wallet: 'MPESA' },
};
const OK = { chargeStatus: 'PUSH_SENT', wallet: 'MPESA', maskedMsisdn: '+258 84 ••• ••12' };

function conflict(retryAfter: string | undefined): Response {
  return new Response(JSON.stringify({ type: 'https://errors.servimatch.pt/conflict', title: 'Conflito', status: 409 }), {
    status: 409,
    headers: { 'content-type': 'application/problem+json', ...(retryAfter ? { 'Retry-After': retryAfter } : {}) },
  });
}

/** `first` responde à primeira chamada ao endpoint; as seguintes têm sucesso. */
function install(endpoint: 'create' | 'payNow', first: Response) {
  const state = { hits: 0 };
  vi.stubGlobal(
    'fetch',
    vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      const url = new URL(urlOf(input), 'http://x').pathname.replace('/api', '');
      const method = methodOf(input, init);
      if (method === 'POST' && url === (endpoint === 'create' ? '/v1/subscriptions' : '/v1/subscriptions/me/payments')) {
        state.hits += 1;
        if (state.hits === 1) return Promise.resolve(first);
        return Promise.resolve(jsonResponse(endpoint === 'create' ? { subscriptionId: 's-1', status: 'PENDING', ...OK } : OK, { status: 202 }));
      }
      if (method === 'GET' && url === '/v1/subscriptions/me') return Promise.resolve(jsonResponse(PENDING));
      return Promise.resolve(new Response('nf', { status: 404 }));
    }),
  );
  return state;
}

const wait = (ms: number) => act(async () => { await vi.advanceTimersByTimeAsync(ms); });

describe('409 + Retry-After', () => {
  beforeEach(() => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
  });
  afterEach(() => {
    vi.useRealTimers();
    vi.unstubAllGlobals();
  });

  it('POST /v1/subscriptions: avisa, bloqueia (focável) e volta a ativar depois do prazo', async () => {
    const state = install('create', conflict('120'));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);

    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));

    const notice = await screen.findByRole('status');
    expect(notice).toHaveTextContent(/dentro de 2 min/i);
    expect(notice).toHaveAttribute('aria-live', 'polite');
    expect(screen.queryByRole('alert')).toBeNull();
    const button = screen.getByRole('button', { name: /pagar/i });
    expect(button).toHaveAttribute('aria-disabled', 'true');
    expect(button).not.toBeDisabled();
    expect(button).toHaveAttribute('aria-describedby', notice.id);

    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(button);
    expect(state.hits).toBe(1);

    await wait(60_000);
    expect(screen.getByRole('status')).toHaveTextContent(/dentro de menos de 1 min/i);
    await wait(61_000);
    expect(screen.queryByText(/dentro de/i)).toBeNull();
    expect(screen.getByRole('button', { name: /pagar/i })).not.toHaveAttribute('aria-disabled');

    await user.click(screen.getByRole('button', { name: /pagar/i }));
    expect(state.hits).toBe(2);
    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
  });

  it('POST /v1/subscriptions sem Retry-After: aviso de fallback sem bloquear nem ErrorState', async () => {
    const state = install('create', conflict(undefined));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));

    expect(await screen.findByRole('status')).toHaveTextContent(/já há um pagamento em curso/i);
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByRole('button', { name: /pagar/i })).not.toHaveAttribute('aria-disabled');
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));
    expect(state.hits).toBe(2);
  });

  it('POST /v1/subscriptions/me/payments: "Pagar agora" bloqueia e reativa', async () => {
    const state = install('payNow', conflict('90'));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<SubscriptionManager subscription={PENDING} />);

    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    expect(await screen.findByRole('status')).toHaveTextContent(/dentro de 2 min/i);
    const button = screen.getByRole('button', { name: 'Pagar agora' });
    expect(button).toHaveAttribute('aria-disabled', 'true');
    expect(button).not.toBeDisabled();
    await user.click(button);
    expect(state.hits).toBe(1);

    await wait(91_000);
    expect(screen.queryByText(/dentro de/i)).toBeNull();
    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    expect(state.hits).toBe(2);
    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
  });

  it('POST /v1/subscriptions/me/payments sem Retry-After: fallback, sem ErrorState', async () => {
    install('payNow', conflict(undefined));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<SubscriptionManager subscription={PENDING} />);
    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    expect(await screen.findByRole('status')).toHaveTextContent(/já há um pagamento em curso/i);
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByRole('button', { name: 'Pagar agora' })).not.toHaveAttribute('aria-disabled');
  });

  it('outros erros mantêm o ErrorState', async () => {
    install('payNow', new Response(JSON.stringify({ type: 'https://errors.servimatch.pt/unknown', title: 'Falhou', status: 500 }), { status: 500, headers: { 'content-type': 'application/problem+json' } }));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<SubscriptionManager subscription={PENDING} />);
    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('Falhou');
  });
});
