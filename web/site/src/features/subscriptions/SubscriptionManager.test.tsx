import { useQuery } from '@tanstack/react-query';
import { act, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, methodOf, urlOf } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import type { Subscription } from '../../services/types';
import { SUBSCRIPTION_QUERY_KEY } from './pushFlow';
import { SubscriptionManager } from './SubscriptionManager';

const BASE: Subscription = {
  id: 's-1',
  providerId: 'p-1',
  planId: 'plan-1',
  status: 'ACTIVE',
  currentPeriodStart: '2026-12-01T00:00:00Z',
  currentPeriodEnd: '2027-01-01T00:00:00Z',
  cancelAtPeriodEnd: false,
  payer: { maskedMsisdn: '+258 84 ••• ••12', wallet: 'MPESA' },
};

let lastBody = '';

function install(extra: Record<string, () => Response> = {}) {
  const seen: string[] = [];
  lastBody = '';
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      if (input instanceof Request && input.method !== 'GET') lastBody = await input.clone().text();
      const key = `${methodOf(input, init)} ${new URL(urlOf(input), 'http://x').pathname.replace('/api', '')}`;
      seen.push(key);
      const handler = extra[key];
      return handler ? handler() : new Response('nf', { status: 404 });
    }),
  );
  return seen;
}

/** Como na página: quem lê a subscrição é a query; o gestor só a mostra. */
function Host({ initial }: { initial: Subscription }) {
  const { data } = useQuery({ queryKey: SUBSCRIPTION_QUERY_KEY, queryFn: () => Promise.resolve(initial), initialData: initial, staleTime: Infinity });
  return <SubscriptionManager subscription={data} />;
}

describe('SubscriptionManager', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('declara a não-renovação com o texto "Não renovar no fim do período"', async () => {
    const seen = install({ 'POST /v1/subscriptions/me/non-renewal': () => jsonResponse({ ...BASE, cancelAtPeriodEnd: true }) });
    const user = userEvent.setup();
    renderWithProviders(<Host initial={BASE} />);
    await user.click(screen.getByRole('button', { name: 'Não renovar no fim do período' }));
    expect(await screen.findByRole('button', { name: 'Retomar renovação' })).toBeInTheDocument();
    expect(seen).toContain('POST /v1/subscriptions/me/non-renewal');
  });

  it('retoma a renovação com DELETE', async () => {
    const seen = install({ 'DELETE /v1/subscriptions/me/non-renewal': () => jsonResponse(BASE) });
    const user = userEvent.setup();
    renderWithProviders(<Host initial={{ ...BASE, cancelAtPeriodEnd: true }} />);
    await user.click(screen.getByRole('button', { name: 'Retomar renovação' }));
    expect(await screen.findByRole('button', { name: 'Não renovar no fim do período' })).toBeInTheDocument();
    expect(seen).toContain('DELETE /v1/subscriptions/me/non-renewal');
  });

  it('mostra "Pagar agora" e o fim da graça quando PAST_DUE, e passa ao estado de confirmar no telemóvel', async () => {
    install({
      'POST /v1/subscriptions/me/payments': () => jsonResponse({ chargeStatus: 'PUSH_SENT', wallet: 'MPESA', maskedMsisdn: '+258 84 ••• ••12' }, { status: 202 }),
      'GET /v1/subscriptions/me': () => jsonResponse({ ...BASE, status: 'PAST_DUE' }),
    });
    const user = userEvent.setup();
    renderWithProviders(<SubscriptionManager subscription={{ ...BASE, status: 'PAST_DUE', graceEndsAt: '2099-01-05T10:00:00Z' }} />);
    expect(screen.getByText(/prazo de graça/i)).toHaveTextContent('05/01/2099');
    await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
    expect(await screen.findByText(/confirme o pagamento no telemóvel/i)).toBeInTheDocument();
  });

  it('trata um fim de graça já passado como terminado e deixa de oferecer "Pagar agora"', () => {
    install();
    renderWithProviders(<SubscriptionManager subscription={{ ...BASE, status: 'PAST_DUE', graceEndsAt: '2020-01-05T10:00:00Z' }} />);
    expect(screen.getByText(/prazo de graça terminou/i)).toHaveTextContent('05/01/2020');
    expect(screen.queryByText(/prazo de graça até/i)).toBeNull();
    expect(screen.getByText(/subscrição vai ser cancelada/i)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Pagar agora' })).toBeNull();
  });

  it('depois de expirar o pedido, volta a oferecer "Pagar agora" e "Tentar de novo"', async () => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
    try {
      install({
        'POST /v1/subscriptions/me/payments': () => jsonResponse({ chargeStatus: 'PUSH_SENT', wallet: 'MPESA', maskedMsisdn: '+258 84 ••• ••12' }, { status: 202 }),
        'GET /v1/subscriptions/me': () => jsonResponse({ ...BASE, status: 'PENDING' }),
      });
      const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
      renderWithProviders(<SubscriptionManager subscription={{ ...BASE, status: 'PENDING' }} />);
      await user.click(screen.getByRole('button', { name: 'Pagar agora' }));
      await screen.findByText(/confirme o pagamento no telemóvel/i);
      expect(screen.queryByRole('button', { name: 'Pagar agora' })).toBeNull();
      await act(async () => {
        await vi.advanceTimersByTimeAsync(15 * 60_000 + 10_000);
      });
      expect(screen.getByRole('button', { name: 'Pagar agora' })).toBeInTheDocument();
      expect(screen.getByRole('button', { name: /tentar de novo/i })).toBeInTheDocument();
    } finally {
      vi.useRealTimers();
    }
  });

  it('não mostra "Pagar agora" quando ACTIVE', () => {
    install();
    renderWithProviders(<SubscriptionManager subscription={BASE} />);
    expect(screen.queryByRole('button', { name: 'Pagar agora' })).toBeNull();
  });

  it('altera o pagador com PUT e mostra só o número mascarado', async () => {
    install({
      'PUT /v1/subscriptions/me/payer': () => jsonResponse({ ...BASE, payer: { maskedMsisdn: '+258 86 ••• ••99', wallet: 'EMOLA' } }),
    });
    const user = userEvent.setup();
    renderWithProviders(<Host initial={BASE} />);
    await user.click(screen.getByRole('button', { name: /alterar pagador/i }));
    await user.type(screen.getByLabelText(/novo número/i), '860000099');
    await user.click(screen.getByRole('button', { name: /guardar pagador/i }));
    expect(await screen.findByText(/86 ••• ••99/)).toBeInTheDocument();
    expect(screen.queryByText(/860000099/)).toBeNull();
    expect(JSON.parse(lastBody)).toEqual({ payerMsisdn: '+258860000099', wallet: 'EMOLA' });
  });
});
