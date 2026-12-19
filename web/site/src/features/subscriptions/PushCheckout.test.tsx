import { act, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, methodOf, urlOf } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import type { SubscriptionPlan } from '../../services/types';
import { PushCheckout } from './PushCheckout';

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

const TYPED = '840000012';
const MASKED = '+258 84 ••• ••12';

interface Calls {
  create: { body: unknown }[];
  payNow: number;
  me: number;
}

function installFetch(options: {
  chargeStatus?: 'PUSH_SENT' | 'ALREADY_PENDING' | 'PAYER_REJECTED' | 'OUTCOME_UNKNOWN';
  activeOnMeCall?: number;
  createProblem?: { status: number; detail: string };
  payNowStatus?: 'PUSH_SENT' | 'PAYER_REJECTED';
}) {
  const calls: Calls = { create: [], payNow: 0, me: 0 };
  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = urlOf(input);
    const method = methodOf(input, init);
    if (url.includes('/v1/subscriptions/me/payments') && method === 'POST') {
      calls.payNow += 1;
      return jsonResponse({ chargeStatus: options.payNowStatus ?? 'PUSH_SENT', wallet: 'MPESA', maskedMsisdn: MASKED }, { status: 202 });
    }
    if (url.includes('/v1/subscriptions/me') && method === 'GET') {
      calls.me += 1;
      const active = options.activeOnMeCall !== undefined && calls.me >= options.activeOnMeCall;
      return jsonResponse({
        id: 's-1',
        providerId: 'p-1',
        planId: PLAN.id,
        status: active ? 'ACTIVE' : 'PENDING',
        payer: { maskedMsisdn: MASKED, wallet: 'MPESA' },
      });
    }
    if (url.endsWith('/v1/subscriptions') && method === 'POST') {
      const body: unknown = input instanceof Request ? await input.clone().json() : undefined;
      calls.create.push({ body });
      if (options.createProblem) {
        return new Response(
          JSON.stringify({ type: 'https://errors.servimatch.pt/validation', title: 'Dados inválidos', status: options.createProblem.status, detail: options.createProblem.detail }),
          { status: options.createProblem.status, headers: { 'content-type': 'application/problem+json' } },
        );
      }
      return jsonResponse(
        { subscriptionId: 's-1', status: 'PENDING', wallet: 'MPESA', maskedMsisdn: MASKED, chargeStatus: options.chargeStatus ?? 'PUSH_SENT' },
        { status: 201 },
      );
    }
    return new Response('not found', { status: 404 });
  });
  vi.stubGlobal('fetch', fetchMock);
  return calls;
}

async function fillAndSubmit(user: ReturnType<typeof userEvent.setup>, digits = TYPED) {
  await user.type(screen.getByLabelText(/número de telemóvel/i), digits);
  await user.click(screen.getByRole('button', { name: /pagar/i }));
}

describe('PushCheckout', () => {
  beforeEach(() => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
  });
  afterEach(() => {
    vi.useRealTimers();
    vi.unstubAllGlobals();
  });

  it('oferece exatamente M-Pesa, e-Mola e mKesh (sem iMali — D22)', () => {
    installFetch({});
    renderWithProviders(<PushCheckout plan={PLAN} />);
    const radios = screen.getAllByRole('radio');
    expect(radios.map((radio) => radio.getAttribute('value'))).toEqual(['MPESA', 'EMOLA', 'MKESH']);
    expect(screen.queryByText(/imali/i)).toBeNull();
  });

  it('pré-seleciona a carteira pelo prefixo mas deixa mudar', async () => {
    installFetch({});
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    const input = screen.getByLabelText(/número de telemóvel/i);

    await user.type(input, '86');
    expect(screen.getByRole('radio', { name: 'e-Mola' })).toBeChecked();
    await user.clear(input);
    await user.type(input, '83');
    expect(screen.getByRole('radio', { name: 'mKesh' })).toBeChecked();
    await user.click(screen.getByRole('radio', { name: 'M-Pesa' }));
    expect(screen.getByRole('radio', { name: 'M-Pesa' })).toBeChecked();
  });

  it('bloqueia um número inválido no cliente, sem chamar o servidor', async () => {
    const calls = installFetch({});
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await fillAndSubmit(user, '8100');
    expect(await screen.findByText(/9 dígitos/i)).toBeInTheDocument();
    expect(calls.create).toHaveLength(0);
  });

  it('envia +258… e a carteira, mostra só o número mascarado e faz poll até ACTIVE', async () => {
    const calls = installFetch({ activeOnMeCall: 3 });
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);

    await fillAndSubmit(user);
    expect(calls.create[0]?.body).toEqual({ planId: PLAN.id, payerMsisdn: `+258${TYPED}`, wallet: 'MPESA' });

    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
    expect(screen.getByText(new RegExp(MASKED.replace(/[+•]/g, '\\$&')))).toBeInTheDocument();
    expect(screen.queryByText(/840000012/)).toBeNull();
    expect(screen.queryByDisplayValue(TYPED)).toBeNull();

    await act(async () => {
      await vi.advanceTimersByTimeAsync(5_000);
    });
    await act(async () => {
      await vi.advanceTimersByTimeAsync(5_000);
    });
    await waitFor(() => expect(screen.getByText(/subscrição ativa/i)).toBeInTheDocument());
    const polls = calls.me;
    await act(async () => {
      await vi.advanceTimersByTimeAsync(30_000);
    });
    expect(calls.me).toBe(polls);
  });

  it('PAYER_REJECTED mostra erro com "Tentar de novo" que chama o pagar-agora', async () => {
    const calls = installFetch({ chargeStatus: 'PAYER_REJECTED' });
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await fillAndSubmit(user);

    await user.click(await screen.findByRole('button', { name: /tentar de novo/i }));
    expect(calls.payNow).toBe(1);
    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
  });

  it('OUTCOME_UNKNOWN mostra "A aguardar confirmação" e continua a fazer poll', async () => {
    installFetch({ chargeStatus: 'OUTCOME_UNKNOWN' });
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await fillAndSubmit(user);
    expect(await screen.findByText(/a aguardar confirmação/i)).toBeInTheDocument();
  });

  it('mostra o detail do 400 do servidor e limpa o número digitado', async () => {
    installFetch({ createProblem: { status: 400, detail: 'Número sem carteira ativa.' } });
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    renderWithProviders(<PushCheckout plan={PLAN} />);
    await fillAndSubmit(user);
    expect(await screen.findByText('Número sem carteira ativa.')).toBeInTheDocument();
    expect(screen.queryByDisplayValue(TYPED)).toBeNull();
  });

  it('para o poll ao fim do TTL de 15 minutos', async () => {
    const calls = installFetch({});
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    const onPendingChange = vi.fn();
    renderWithProviders(<PushCheckout plan={PLAN} onPendingChange={onPendingChange} />);
    await fillAndSubmit(user);
    await screen.findByText(/confirme o pagamento no telemóvel/i);
    expect(onPendingChange).toHaveBeenLastCalledWith(true);

    await act(async () => {
      await vi.advanceTimersByTimeAsync(15 * 60_000 + 10_000);
    });
    const polls = calls.me;
    await act(async () => {
      await vi.advanceTimersByTimeAsync(60_000);
    });
    expect(calls.me).toBe(polls);
    expect(onPendingChange).toHaveBeenLastCalledWith(false);
    expect(screen.getByText(/pedido expirou/i)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: /tentar de novo/i }));
    expect(calls.payNow).toBe(1);
    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
  });
});
