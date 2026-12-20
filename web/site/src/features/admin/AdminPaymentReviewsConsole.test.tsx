import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, methodOf, problemResponse, urlOf } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import { AdminPaymentReviewsConsole } from './AdminPaymentReviewsConsole';

const BASE = {
  providerId: 'pr-1',
  amount: { amountCents: 50000, currency: 'MZN' },
  status: 'SUCCEEDED',
  requiresManualReview: true,
  createdAt: '2026-07-01T10:00:00Z',
  payer: { maskedMsisdn: '+258 84 ••• ••12', wallet: 'MPESA' },
};
const P1 = { ...BASE, id: 'p1', reviewReason: 'AMOUNT_MISMATCH', resolution: null };
const P2 = { ...BASE, id: 'p2', reviewReason: 'DUPLICATE_PAYMENT', resolution: null };
const P3 = {
  ...BASE,
  id: 'p3',
  reviewReason: 'CYCLE_MISMATCH',
  resolution: { outcome: 'NO_ACTION_NEEDED', note: 'ok', reviewedAt: '2026-07-02T10:00:00Z', reviewedBy: 'a1' },
};

interface Captured {
  keys: string[];
  bodies: string[];
  lists: string[];
}

function install(
  resolve: () => Response,
  firstPage: { items: unknown[]; page: { nextCursor: string | null } } = { items: [P1, P3], page: { nextCursor: 'c2' } },
): Captured {
  const captured: Captured = { keys: [], bodies: [], lists: [] };
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = urlOf(input);
      if (url.includes('/review-resolution') && methodOf(input, init) === 'POST') {
        const request = input as Request;
        captured.keys.push(request.headers.get('Idempotency-Key') ?? '');
        captured.bodies.push(await request.clone().text());
        return resolve();
      }
      if (url.includes('/v1/admin/payments')) {
        captured.lists.push(url);
        return jsonResponse(url.includes('cursor=c2') ? { items: [P2], page: { nextCursor: null } } : firstPage);
      }
      return new Response('nf', { status: 404 });
    }),
  );
  return captured;
}

async function openResolve(user: ReturnType<typeof userEvent.setup>) {
  const reason = await screen.findByText('Montante diferente do preço acordado');
  await user.click(within(reason.closest('tr') as HTMLElement).getByRole('button', { name: /resolver/i }));
  return screen.findByRole('dialog');
}

describe('AdminPaymentReviewsConsole', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('lista com pagador mascarado, motivo em pt e pede só requiresManualReview=true', async () => {
    const captured = install(() => jsonResponse({}));
    renderWithProviders(<AdminPaymentReviewsConsole />);
    expect(await screen.findByText('Montante diferente do preço acordado')).toBeInTheDocument();
    expect(screen.getAllByText(/\+258 84 ••• ••12/).length).toBeGreaterThan(0);
    expect(captured.lists[0]).toContain('requiresManualReview=true');
    // resolvidos escondidos por omissão
    expect(screen.queryByText('Não corresponde ao ciclo da subscrição')).toBeNull();
    await userEvent.setup().click(screen.getByLabelText(/incluir já resolvidos/i));
    expect(screen.getByText('Não corresponde ao ciclo da subscrição')).toBeInTheDocument();
  });

  it('carrega mais por cursor', async () => {
    const captured = install(() => jsonResponse({}));
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    await user.click(await screen.findByRole('button', { name: /carregar mais/i }));
    expect(await screen.findByText('Pagamento duplicado no mesmo ciclo')).toBeInTheDocument();
    expect(captured.lists.some((u) => u.includes('cursor=c2'))).toBe(true);
    expect(screen.queryByRole('button', { name: /carregar mais/i })).toBeNull();
  });

  it('mostra o estado vazio', async () => {
    install(() => jsonResponse({}), { items: [], page: { nextCursor: null } });
    renderWithProviders(<AdminPaymentReviewsConsole />);
    expect(await screen.findByText('Sem pagamentos em revisão')).toBeInTheDocument();
  });

  it('resolve: envia Idempotency-Key e atualiza a linha', async () => {
    const captured = install(() =>
      jsonResponse({ ...P1, resolution: { outcome: 'REFUNDED_EXTERNALLY', note: 'Devolvido', reviewedAt: '2026-07-03T10:00:00Z', reviewedBy: 'a1' } }),
    );
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    const dialog = await openResolve(user);
    expect(within(dialog).getByText(/não altera a subscrição/i)).toBeInTheDocument();
    expect(within(dialog).getByText(/fora da aplicação/i, { selector: 'p' })).toBeInTheDocument();
    await user.click(within(dialog).getByLabelText('Reembolsado fora da aplicação'));
    await user.type(within(dialog).getByLabelText(/justificação/i), 'Devolvido');
    expect(within(dialog).getByText('9/2000')).toBeInTheDocument();
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
    expect(JSON.parse(captured.bodies[0] ?? '{}')).toEqual({ outcome: 'REFUNDED_EXTERNALLY', note: 'Devolvido' });
    expect(captured.keys[0]).toMatch(/^[0-9a-f-]{36}$/);
    expect(screen.getByText('Revisão resolvida.')).toBeInTheDocument();
    // a linha deixa de ter ação e passa a mostrar a resolução
    await userEvent.setup().click(screen.getByLabelText(/incluir já resolvidos/i));
    expect(screen.getByText('Reembolsado fora da aplicação')).toBeInTheDocument();
  });

  it('exige justificação', async () => {
    const captured = install(() => jsonResponse({}));
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    const dialog = await openResolve(user);
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    expect(await within(dialog).findByText('Indica a justificação da resolução.')).toBeInTheDocument();
    expect(captured.bodies).toHaveLength(0);
  });

  it('retry de rede reutiliza a Idempotency-Key; editar gera outra', async () => {
    let calls = 0;
    const captured = install(() => {
      calls += 1;
      if (calls === 1) throw new TypeError('network');
      return problemResponse(400, 'https://errors.servimatch.pt/validation', 'Pedido inválido');
    });
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    const dialog = await openResolve(user);
    await user.type(within(dialog).getByLabelText(/justificação/i), 'x');
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    await waitFor(() => expect(captured.keys).toHaveLength(1));
    await user.click(await within(dialog).findByRole('button', { name: /^resolver$/i }));
    await waitFor(() => expect(captured.keys).toHaveLength(2));
    expect(captured.keys[1]).toBe(captured.keys[0]);
    await user.type(within(dialog).getByLabelText(/justificação/i), 'y');
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    await waitFor(() => expect(captured.keys).toHaveLength(3));
    expect(captured.keys[2]).not.toBe(captured.keys[0]);
  });

  it('400 aparece inline no diálogo', async () => {
    install(() => problemResponse(400, 'https://errors.servimatch.pt/validation', 'Justificação inválida'));
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    const dialog = await openResolve(user);
    await user.type(within(dialog).getByLabelText(/justificação/i), 'x');
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    expect(await within(dialog).findByText('Justificação inválida')).toBeInTheDocument();
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  it('409 já resolvido: mensagem clara e a lista é recarregada', async () => {
    const captured = install(() => problemResponse(409, 'https://errors.servimatch.pt/payment-review-already-resolved', 'Já resolvido'));
    const user = userEvent.setup();
    renderWithProviders(<AdminPaymentReviewsConsole />);
    const dialog = await openResolve(user);
    await user.type(within(dialog).getByLabelText(/justificação/i), 'x');
    const listsBefore = captured.lists.length;
    await user.click(within(dialog).getByRole('button', { name: /^resolver$/i }));
    expect(await screen.findByText(/já foi resolvido ou deixou de estar marcado/i)).toBeInTheDocument();
    expect(screen.queryByRole('dialog')).toBeNull();
    await waitFor(() => expect(captured.lists.length).toBeGreaterThan(listsBefore));
  });
});
