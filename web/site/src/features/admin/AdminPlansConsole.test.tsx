import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, methodOf, urlOf } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import { AdminPlansConsole } from './AdminPlansConsole';

const PLANS = [
  { id: 'a', code: 'basic', name: 'Basic', price: { amountCents: 50000, currency: 'MZN' }, interval: 'MONTHLY', maxCategories: 1, maxAreas: 2, rankingBoost: 0, hasBadge: false, active: true },
  { id: 'b', code: 'legacy', name: 'Legacy', price: { amountCents: 90000, currency: 'MZN' }, interval: 'MONTHLY', maxCategories: null, maxAreas: null, rankingBoost: 5, hasBadge: true, active: false },
];

let putBody = '';

function install(putResponse?: () => Response) {
  putBody = '';
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = urlOf(input);
      const method = methodOf(input, init);
      if (url.includes('/v1/admin/subscription-plans/basic') && method === 'PUT') {
        if (input instanceof Request) putBody = await input.clone().text();
        return putResponse ? putResponse() : jsonResponse({ ...PLANS[0], ...JSON.parse(putBody) });
      }
      if (url.includes('/v1/admin/subscription-plans')) return jsonResponse(PLANS);
      return new Response('nf', { status: 404 });
    }),
  );
}

async function openBasic(user: ReturnType<typeof userEvent.setup>) {
  const row = (await screen.findByText('Basic')).closest('li') as HTMLElement;
  await user.click(within(row).getByRole('button', { name: /editar/i }));
}

describe('AdminPlansConsole', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('lista planos, incluindo inativos', async () => {
    install();
    renderWithProviders(<AdminPlansConsole />);
    expect(await screen.findByText('Basic')).toBeInTheDocument();
    expect(screen.getByText('Legacy')).toBeInTheDocument();
    expect(screen.getByText('Inativo')).toBeInTheDocument();
  });

  it('mostra o estado de erro quando a lista falha', async () => {
    vi.stubGlobal('fetch', vi.fn(() => new Response(JSON.stringify({ type: 'https://errors.servimatch.pt/forbidden', title: 'Proibido', status: 403, detail: 'Sem permissão.' }), { status: 403, headers: { 'content-type': 'application/problem+json' } })));
    renderWithProviders(<AdminPlansConsole />);
    expect(await screen.findByText('Sem permissão.')).toBeInTheDocument();
  });

  it('a moeda não é editável e as notas D8/D20 aparecem', async () => {
    install();
    const user = userEvent.setup();
    renderWithProviders(<AdminPlansConsole />);
    await openBasic(user);
    expect(screen.getByText('MZN')).toBeInTheDocument();
    expect(screen.queryByLabelText(/moeda/i)).toBeNull();
    expect(screen.getByText('Alterar o preço só se aplica a novas subscrições')).toBeInTheDocument();
    expect(screen.getByText('Aplica-se de imediato; quem já excede mantém o que tem')).toBeInTheDocument();
  });

  it('bloqueia preço abaixo de 10 MT sem chamar o servidor', async () => {
    install();
    const user = userEvent.setup();
    renderWithProviders(<AdminPlansConsole />);
    await openBasic(user);
    const price = screen.getByLabelText(/preço/i);
    await user.clear(price);
    await user.type(price, '5');
    await user.click(screen.getByRole('button', { name: /guardar plano/i }));
    expect(await screen.findByText('O preço mínimo é 10 MT.')).toBeInTheDocument();
    expect(putBody).toBe('');
  });

  it('limite vazio vira null no corpo do PUT', async () => {
    install();
    const user = userEvent.setup();
    renderWithProviders(<AdminPlansConsole />);
    await openBasic(user);
    await user.clear(screen.getByLabelText(/máximo de categorias/i));
    await user.click(screen.getByRole('button', { name: /guardar plano/i }));
    expect(await screen.findByText(/plano guardado/i)).toBeInTheDocument();
    expect(JSON.parse(putBody)).toMatchObject({ maxCategories: null, maxAreas: 2, price: { amountCents: 50000, currency: 'MZN' } });
  });

  it('mostra o detail do 403 do servidor', async () => {
    install(() => new Response(JSON.stringify({ type: 'https://errors.servimatch.pt/forbidden', title: 'Proibido', status: 403, detail: 'Só administradores.' }), { status: 403, headers: { 'content-type': 'application/problem+json' } }));
    const user = userEvent.setup();
    renderWithProviders(<AdminPlansConsole />);
    await openBasic(user);
    await user.click(screen.getByRole('button', { name: /guardar plano/i }));
    expect(await screen.findByText('Só administradores.')).toBeInTheDocument();
  });
});
