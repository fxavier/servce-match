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

/** `queue` responde às primeiras chamadas ao endpoint; depois, sucesso. */
function install(endpoint: 'create' | 'payNow', first: Response | Response[], payNowQueue: Response[] = []) {
  const queue = Array.isArray(first) ? [...first] : [first];
  const payQueue = [...payNowQueue];
  const state = { hits: 0, payHits: 0 };
  const ok = (e: 'create' | 'payNow', status: string) =>
    jsonResponse(e === 'create' ? { subscriptionId: 's-1', status: 'PENDING', ...OK, chargeStatus: status } : { ...OK, chargeStatus: status }, { status: e === 'create' ? 201 : 202 });
  vi.stubGlobal(
    'fetch',
    vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      const url = new URL(urlOf(input), 'http://x').pathname.replace('/api', '');
      const method = methodOf(input, init);
      if (method === 'POST' && url === '/v1/subscriptions') {
        state.hits += endpoint === 'create' ? 1 : 0;
        return Promise.resolve((endpoint === 'create' ? queue.shift() : undefined) ?? ok('create', 'PUSH_SENT'));
      }
      if (method === 'POST' && url === '/v1/subscriptions/me/payments') {
        const mine = endpoint === 'payNow' ? queue : payQueue;
        state.hits += endpoint === 'payNow' ? 1 : 0;
        state.payHits += 1;
        return Promise.resolve(mine.shift() ?? ok('payNow', 'PUSH_SENT'));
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

    const notice = await screen.findByText(/dentro de 2 min/i);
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
    expect(screen.getByText(/dentro de menos de 1 min/i)).toBeInTheDocument();
    await wait(61_000);
    expect(screen.queryByText(/dentro de/i)).toBeNull();
    expect(screen.getByText('Já pode tentar novamente.')).toBeInTheDocument();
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

    expect(await screen.findByText(/não é possível alterar o plano nem o número pagador/i)).toBeInTheDocument();
    expect(screen.queryByText(/nada para pagar/i)).toBeNull();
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
    expect(await screen.findByText(/dentro de 2 min/i)).toBeInTheDocument();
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
    expect(await screen.findByText(/já há um pagamento em curso/i)).toBeInTheDocument();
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

  it('Retry-After: 0 nunca falha em silêncio: mostra o aviso e não bloqueia', async () => {
    const state = install('create', conflict('0'));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));
    expect(await screen.findByText(/já há um pagamento em curso/i)).toBeInTheDocument();
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByRole('button', { name: /pagar/i })).not.toHaveAttribute('aria-disabled');
    expect(state.hits).toBe(1);
  });

  it('a região viva está montada antes de qualquer conflito', () => {
    install('payNow', conflict('60'));
    renderWithProviders(<SubscriptionManager subscription={PENDING} />);
    const region = screen.getByRole('status');
    expect(region).toBeEmptyDOMElement();
    expect(region).toHaveAttribute('aria-live', 'polite');
  });

  it('Enter no formulário enquanto bloqueado não envia', async () => {
    const state = install('create', conflict('300'));
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));
    await screen.findByText(/dentro de 5 min/i);
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012{Enter}');
    expect(state.hits).toBe(1);
  });

  it('"Tentar de novo" (recusado) fica bloqueado num 409 com Retry-After e reativa', async () => {
    const state = install('create', jsonResponse({ subscriptionId: 's-1', status: 'PENDING', ...OK, chargeStatus: 'PAYER_REJECTED' }, { status: 201 }), [conflict('120')]);
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await user.type(screen.getByLabelText(/número de telemóvel/i), '840000012');
    await user.click(screen.getByRole('button', { name: /pagar/i }));
    await user.click(await screen.findByRole('button', { name: /tentar de novo/i }));
    await screen.findByText(/dentro de 2 min/i);
    const retry = screen.getByRole('button', { name: /tentar de novo/i });
    expect(retry).toHaveAttribute('aria-disabled', 'true');
    expect(retry).not.toBeDisabled();
    await user.click(retry);
    expect(state.payHits).toBe(1);
    await wait(121_000);
    expect(screen.getByRole('button', { name: /tentar de novo/i })).not.toHaveAttribute('aria-disabled');
    await user.click(screen.getByRole('button', { name: /tentar de novo/i }));
    expect(state.payHits).toBe(2);
  });

  it('"Tentar de novo" (expirado) fica bloqueado num 409 com Retry-After', async () => {
    const state = install('payNow', [jsonResponse(OK, { status: 202 }), conflict('120')]);
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<SubscriptionManager subscription={PENDING} />);
    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    await screen.findByText(/confirme o pagamento no telemóvel/i);
    await wait(15 * 60_000 + 10_000);
    await user.click(screen.getByRole('button', { name: /tentar de novo/i }));
    await screen.findByText(/dentro de 2 min/i);
    expect(screen.getByRole('button', { name: /tentar de novo/i })).toHaveAttribute('aria-disabled', 'true');
    await user.click(screen.getByRole('button', { name: /tentar de novo/i }));
    expect(state.hits).toBe(2);
  });
});
