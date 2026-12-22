import { afterEach, describe, expect, it, vi } from 'vitest';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { testConfig } from './testConfig.js';
import { createTestOidcSetup, tokenErrorResponse, tokenSuccessResponse } from './testOidc.js';
import { createKeycloakAdminMock } from './testKeycloakAdmin.js';
import { getCsrf } from './testHttp.js';

const ACCOUNT = { email: 'nova@example.test', password: 'Sup3r$ecreto!', name: 'Nova Conta', role: 'CUSTOMER' };
const CREDENTIALS = { email: ACCOUNT.email, password: ACCOUNT.password };

async function build(overrides: Parameters<typeof testConfig>[0] = {}) {
  const oidc = await createTestOidcSetup();
  const config = testConfig({ legacyOidcFlow: { enabled: false }, ...overrides });
  const admin = createKeycloakAdminMock(config.keycloak.adminApiBaseUrl);
  const fetchMock = vi.fn(admin.fetchMock);
  vi.stubGlobal('fetch', fetchMock);
  oidc.setGrantHandler('client_credentials', () => tokenSuccessResponse({ access_token: 'admin-token' }));
  const passwordScopes: unknown[] = [];
  oidc.setGrantHandler('password', (form) => {
    passwordScopes.push(form.get('scope'));
    return form.get('password') === ACCOUNT.password
      ? tokenSuccessResponse({ access_token: oidc.fakeAccessToken('u1', ['CUSTOMER']), refresh_token: 'rt-1' })
      : tokenErrorResponse(401, 'invalid_grant');
  });
  const app = createApp({ config, oidcConfig: oidc.oidcConfig });
  return { app, admin, oidc, fetchMock, passwordScopes };
}

describe('/auth/native/** (ADR-0021)', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('registo seguido de login dá tokens à app, sem CSRF nem cookies', async () => {
    const { app, admin, passwordScopes } = await build();
    const registered = await request(app).post('/auth/native/register').send(ACCOUNT);
    expect(registered.status).toBe(201);
    expect(registered.body).toEqual({ registered: true });
    expect(admin.roleAssignments.get(admin.usersByEmail.get(ACCOUNT.email)!)).toBe('CUSTOMER');

    const login = await request(app).post('/auth/native/login').send(CREDENTIALS);
    expect(login.status).toBe(200);
    expect(Object.keys(login.body).sort()).toEqual(['accessToken', 'expiresIn', 'refreshToken']);
    expect(login.headers['cache-control']).toBe('no-store');
    expect(passwordScopes).toEqual(['openid profile email offline_access']);
    for (const res of [registered, login]) expect(res.headers['set-cookie']).toBeUndefined();
  });

  it('email já registado é indistinguível de email novo (estado, corpo e cabeçalhos)', async () => {
    const { app, admin } = await build();
    admin.usersByEmail.set('existe@example.test', 'kc-1');
    const fresh = await request(app).post('/auth/native/register').send(ACCOUNT);
    const existing = await request(app).post('/auth/native/register').send({ ...ACCOUNT, email: 'existe@example.test' });
    expect(existing.status).toBe(fresh.status);
    expect(existing.body).toEqual(fresh.body);
    expect(Object.keys(existing.headers)).toEqual(Object.keys(fresh.headers));
  });

  it('um valor que só o Keycloak recusa não distingue email novo de existente', async () => {
    const { app, admin } = await build();
    admin.usersByEmail.set('existe@example.test', 'kc-1');
    const existing = await request(app).post('/auth/native/register').send({ ...ACCOUNT, email: 'existe@example.test' });
    admin.controls.forceCreateUserStatus(400);
    const fresh = await request(app).post('/auth/native/register').send(ACCOUNT);
    expect(fresh.status).toBe(201);
    expect(fresh.body).toEqual(existing.body);
    expect(Object.keys(fresh.headers)).toEqual(Object.keys(existing.headers));
  });

  it('nome, password e email que o Keycloak recusaria param no BFF', async () => {
    const { app, fetchMock } = await build();
    for (const [patch, type] of [
      [{ name: '<a>' }, 'invalid-registration'],
      [{ password: 'Abcdefgh1é' }, 'weak-password'],
      [{ email: `${'a'.repeat(250)}@b.mz` }, 'invalid-registration'],
    ] as const) {
      const res = await request(app).post('/auth/native/register').send({ ...ACCOUNT, ...patch });
      expect(res.status).toBe(400);
      expect(res.body.type).toBe(`https://errors.servimatch.pt/${type}`);
    }
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('a quota de login depois do registo é igual para email novo e existente', async () => {
    const left: number[] = [];
    for (const existing of [false, true]) {
      const { app, admin } = await build();
      if (existing) admin.usersByEmail.set(ACCOUNT.email, 'kc-1');
      await request(app).post('/auth/native/register').send(ACCOUNT);
      let ok = 0;
      while ((await request(app).post('/auth/native/login').send(CREDENTIALS)).status === 200) ok += 1;
      left.push(ok);
    }
    expect(left).toEqual([4, 4]);
  });

  it('role ADMIN é recusada sem contactar o Keycloak', async () => {
    const { app, fetchMock } = await build();
    const res = await request(app).post('/auth/native/register').send({ ...ACCOUNT, role: 'ADMIN' });
    expect(res.status).toBe(400);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('credenciais erradas: 401 sem tokens', async () => {
    const { app } = await build();
    const res = await request(app).post('/auth/native/login').send({ ...CREDENTIALS, password: 'errada' });
    expect(res.status).toBe(401);
    expect(res.body.type).toBe('https://errors.servimatch.pt/invalid-credentials');
    expect(JSON.stringify(res.body)).not.toContain('oken');
  });

  it.each([
    ['Origin', 'https://site-de-terceiro.test'],
    ['Origin', 'null'],
    ['Sec-Fetch-Site', 'same-origin'],
  ])('recusa browsers (%s: %s)', async (header, value) => {
    const { app } = await build();
    for (const path of ['register', 'login', 'refresh', 'logout', 'LOGIN/']) {
      const res = await request(app).post(`/auth/native/${path}`).set(header, value).send(CREDENTIALS);
      expect(res.status, path).toBe(403);
    }
  });

  it('recusa corpos que não são JSON (o que um formulário HTML consegue enviar)', async () => {
    const { app } = await build();
    const res = await request(app).post('/auth/native/login').type('text/plain').send(JSON.stringify(CREDENTIALS));
    expect(res.status).toBe(415);
  });

  it('JSON inválido não ecoa o corpo', async () => {
    const { app } = await build();
    const res = await request(app).post('/auth/native/login').type('application/json').send('{"password":"segredo');
    expect(res.status).toBe(400);
    expect(res.text).not.toContain('segredo');
  });

  it('interruptor desligado: fecha registo e login, mas renova e termina sessões', async () => {
    const { app, oidc, fetchMock, passwordScopes } = await build({ nativeAuth: { enabled: false } });
    oidc.setGrantHandler('refresh_token', () =>
      tokenSuccessResponse({ access_token: oidc.fakeAccessToken('u1', ['CUSTOMER']), refresh_token: 'rt-2' }),
    );
    for (const path of ['register', 'login', 'LOGIN/']) {
      const res = await request(app).post(`/auth/native/${path}`).send(ACCOUNT);
      expect(res.status, path).toBe(503);
      expect(res.body.type).toBe('https://errors.servimatch.pt/native-auth-disabled');
    }
    expect(fetchMock).not.toHaveBeenCalled();
    expect(passwordScopes).toEqual([]);
    expect((await request(app).post('/auth/native/refresh').send({ refreshToken: 'rt-1' })).status).toBe(200);
    expect((await request(app).post('/auth/native/logout').send({ refreshToken: 'rt-2' })).status).toBe(204);
  });

  it('ADMIN não obtém tokens no login nem na renovação, e a sessão é revogada', async () => {
    const { app, oidc } = await build();
    const admin = (refresh_token: string) => () =>
      tokenSuccessResponse({ access_token: oidc.fakeAccessToken('a1', ['ADMIN', 'CUSTOMER']), refresh_token });
    oidc.setGrantHandler('password', admin('rt-login'));
    oidc.setGrantHandler('refresh_token', admin('rt-refresh'));
    const login = await request(app).post('/auth/native/login').send(CREDENTIALS);
    const refresh = await request(app).post('/auth/native/refresh').send({ refreshToken: 'rt-1' });
    for (const res of [login, refresh]) {
      expect(res.status).toBe(403);
      expect(res.body.type).toBe('https://errors.servimatch.pt/account-not-allowed');
      expect(res.text).not.toContain('oken');
    }
    expect(oidc.revokedTokens).toEqual(['rt-login', 'rt-refresh']);
  });

  it('a isenção de CSRF não chega às rotas do web nem a caminhos desconhecidos', async () => {
    const { app } = await build();
    for (const path of [
      '/auth/register',
      '/auth/login',
      '/auth/logout',
      '/api/v1/requests',
      '/auth/native/outra',
      '/auth/native/../login',
      '/auth/nativex/login',
    ]) {
      const res = await request(app).post(path).send(ACCOUNT);
      expect(res.status, path).toBe(403);
      expect(res.body.type, path).toBe('https://errors.servimatch.pt/csrf-rejected');
    }
  });

  it('alternar entre web e app não duplica a quota por email', async () => {
    const { app } = await build();
    const csrf = await getCsrf(app);
    for (let i = 0; i < 5; i += 1) {
      const res =
        i % 2 === 0
          ? await request(app).post('/auth/native/login').send(CREDENTIALS)
          : await request(app)
              .post('/auth/login')
              .set('Cookie', [csrf.cookie])
              .set('X-CSRF-Token', csrf.token)
              .send(CREDENTIALS);
      expect(res.status).toBe(200);
    }
    const blocked = await request(app).post('/auth/native/login').send(CREDENTIALS);
    expect(blocked.status).toBe(429);
    expect(blocked.headers['retry-after']).toBeDefined();
  });

  it('limite diário de registos por IP, com X-Forwarded-For forjado ignorado', async () => {
    const { app } = await build({
      authRateLimit: { windowMs: 60_000, maxPerIp: 20, maxPerEmail: 5, maxRegistrationsPerIpPerDay: 2 },
    });
    const statuses: number[] = [];
    for (let i = 0; i < 3; i += 1) {
      const res = await request(app)
        .post('/auth/native/register')
        .set('X-Forwarded-For', `10.0.0.${i}`)
        .send({ ...ACCOUNT, email: `n${i}@example.test` });
      statuses.push(res.status);
    }
    expect(statuses).toEqual([201, 201, 429]);
  });

  it('renova; só invalid_grant termina a sessão, uma falha do IdP não', async () => {
    const { app, oidc } = await build();
    const at2 = oidc.fakeAccessToken('u1', ['CUSTOMER']);
    oidc.setGrantHandler('refresh_token', (form) => {
      if (form.get('refresh_token') === 'rt-1') return tokenSuccessResponse({ access_token: at2, refresh_token: 'rt-2' });
      if (form.get('refresh_token') === 'velho') return tokenErrorResponse(400, 'invalid_grant');
      return new Response('em baixo', { status: 503 });
    });
    const refresh = (refreshToken?: string) => request(app).post('/auth/native/refresh').send({ refreshToken });
    const ok = await refresh('rt-1');
    expect(ok.status).toBe(200);
    expect(ok.body).toMatchObject({ accessToken: at2, refreshToken: 'rt-2' });
    expect((await refresh('velho')).status).toBe(401);
    expect((await refresh('outro')).status).toBe(502);
    expect((await refresh()).status).toBe(400);
  });

  it('logout revoga o refresh token', async () => {
    const { app, oidc } = await build();
    const res = await request(app).post('/auth/native/logout').send({ refreshToken: 'rt-1' });
    expect(res.status).toBe(204);
    expect(oidc.revokedTokens).toEqual(['rt-1']);
  });

  it('a password nunca aparece nos logs', async () => {
    const lines: string[] = [];
    for (const level of ['log', 'info', 'warn', 'error'] as const) {
      vi.spyOn(console, level).mockImplementation((...args) => void lines.push(JSON.stringify(args)));
    }
    const { app, admin } = await build();
    await request(app).post('/auth/native/register').send(ACCOUNT);
    await request(app).post('/auth/native/register').send(ACCOUNT);
    await request(app).post('/auth/native/login').send({ ...CREDENTIALS, password: `${ACCOUNT.password}x` });
    admin.controls.forceCreateUserStatus(500);
    await request(app).post('/auth/native/register').send({ ...ACCOUNT, email: 'b@example.test' });
    expect(lines.length).toBeGreaterThan(0);
    expect(lines.join()).not.toContain(ACCOUNT.password);
    expect(lines.join()).not.toContain('example.test');
  });
});
