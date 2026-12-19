import { afterEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, problemResponse, urlOf } from '../../test/mockFetch';
import { regionsServiceHttp } from './regionsService';

describe('regionsServiceHttp.list', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('devolve as províncias com distritos de GET /v1/regions', async () => {
    const provinces = [{ code: 'MZ-MPM', name: 'Cidade de Maputo', districts: [{ code: 'MOZ.011.001', name: 'KaMpfumo' }] }];
    const fetchMock = vi.fn((input: RequestInfo | URL) => {
      expect(urlOf(input)).toContain('/v1/regions');
      return jsonResponse(provinces);
    });
    vi.stubGlobal('fetch', fetchMock);

    await expect(regionsServiceHttp.list()).resolves.toEqual(provinces);
  });

  it('lança ProblemDetails em 429', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(() => problemResponse(429, 'https://errors.servimatch.pt/rate-limited', 'Limite excedido.')),
    );
    await expect(regionsServiceHttp.list()).rejects.toMatchObject({ status: 429 });
  });
});
