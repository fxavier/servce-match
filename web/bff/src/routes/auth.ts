import { randomUUID } from 'node:crypto';
import { Router, type Request, type Response } from 'express';
import * as client from 'openid-client';
import type { Config } from '../config.js';
import {
  OIDC_TRANSIT_COOKIE,
  SESSION_COOKIE,
  clearOidcTransitCookie,
  clearSessionCookie,
  readCookie,
  setOidcTransitCookie,
  setSessionCookie,
} from '../cookies.js';
import { createNativeAuthRouter } from './nativeAuth.js';
import { isAllowedRealmRole, KeycloakAdminClient, KeycloakAdminError } from '../keycloakAdmin.js';
import { withNormalizedTiming } from '../loginTiming.js';
import { validatePassword } from '../passwordPolicy.js';
import { AuthAttemptLimiter, FixedWindowRateLimiter } from '../rateLimit.js';
import { sendProblem } from '../problemDetails.js';
import { signPayload, verifyPayload } from '../signedCookie.js';
import type { SessionRecord, SessionStore } from '../session.js';

interface OidcTransitPayload {
  state: string;
  nonce: string;
  codeVerifier: string;
  /** Caminho relativo na SPA para onde voltar após o login. Nunca uma URL absoluta — evita open redirect. */
  returnTo: string;
}

export interface AuthDeps {
  config: Config;
  oidcConfig: client.Configuration;
  sessions: SessionStore;
  /** Injetável nos testes; por omissão constrói um cliente real. */
  adminClient?: KeycloakAdminClient;
  loginLimiter?: AuthAttemptLimiter;
  registerLimiter?: AuthAttemptLimiter;
}

const SCOPE = 'openid profile email';
const DIRECT_GRANT_SCOPE = 'openid profile email';
/** A app fica com sessão longa no secure storage, como no fluxo RFC 8252 (ADR-0009). */
const NATIVE_GRANT_SCOPE = `${DIRECT_GRANT_SCOPE} offline_access`;
const DAY_MS = 24 * 60 * 60 * 1000;

/**
 * Só aceita caminhos relativos internos como destino pós-login/logout —
 * nunca uma URL absoluta (open redirect). Browsers normalizam `\` para `/`
 * em URLs, por isso `/\evil.com` ou `\/evil.com` viram, na prática,
 * `//evil.com` (protocol-relative) — a mesma classe de bypass do
 * CVE-2025-68470 no react-router. Normaliza antes de validar.
 */
export function sanitizeReturnTo(value: unknown): string {
  if (typeof value !== 'string' || value.length === 0) {
    return '/';
  }
  const normalized = value.replace(/\\/g, '/');
  if (!normalized.startsWith('/') || normalized.startsWith('//')) {
    return '/';
  }
  return value;
}

function clientIp(req: Request): string {
  return req.ip ?? req.socket.remoteAddress ?? 'unknown';
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
/** RFC 5321. O email é chave dos limitadores: sem teto, enchia a memória. */
const MAX_EMAIL_LENGTH = 254;
/** Carateres que o Keycloak recusa em nomes, para o erro ser explicado aqui. */
// eslint-disable-next-line no-control-regex
const NAME_RE = /^[^<>&"\v$%!#?§;*~/\\|^=[\]{}()\x00-\x1f\x7f]{1,255}$/;

function isNonEmptyString(value: unknown): value is string {
  return typeof value === 'string' && value.trim().length > 0;
}

function splitName(name: string): { firstName: string; lastName: string } {
  const trimmed = name.trim().replace(/\s+/g, ' ');
  const spaceIndex = trimmed.indexOf(' ');
  if (spaceIndex === -1) {
    return { firstName: trimmed, lastName: trimmed };
  }
  return { firstName: trimmed.slice(0, spaceIndex), lastName: trimmed.slice(spaceIndex + 1) };
}

function publicUser(session: SessionRecord) {
  return {
    sub: session.user.sub,
    email: session.user.email,
    username: session.user.username,
    roles: session.user.roles,
  };
}

/** Erro normalizado de uma tentativa de login falhada — nunca chega ao corpo da resposta, só a logs. */
class LoginAttemptFailed extends Error {
  constructor(readonly reason: string) {
    super('login-attempt-failed');
  }
}

/**
 * Rotas de credenciais do web (`router`, atrás do CSRF) e da app móvel
 * (`nativeRouter`, ADR-0021, sem cookies). Nascem juntas porque partilham o
 * núcleo de registo/login e **as mesmas instâncias** dos limitadores: dois
 * limitadores dariam o dobro do orçamento a quem alternasse de rota.
 */
export function createAuthRouters({
  config,
  oidcConfig,
  sessions,
  adminClient = new KeycloakAdminClient(config, oidcConfig),
  loginLimiter = new AuthAttemptLimiter(
    config.authRateLimit.windowMs,
    config.authRateLimit.maxPerIp,
    config.authRateLimit.maxPerEmail,
  ),
  registerLimiter = new AuthAttemptLimiter(
    config.authRateLimit.windowMs,
    config.authRateLimit.maxPerIp,
    config.authRateLimit.maxPerEmail,
  ),
}: AuthDeps): { router: Router; nativeRouter: Router } {
  const router = Router();
  const registerPerDay = new FixedWindowRateLimiter(DAY_MS, config.authRateLimit.maxRegistrationsPerIpPerDay);
  const redirectUri = `${config.bffOrigin}/auth/callback`;

  /**
   * Executa o Direct Access Grant (ROPC, ADR-0012 D3) — nunca reencaminha a
   * resposta do Keycloak, só o resultado (tokens em sucesso, exceção
   * normalizada em falha). A password vive só neste pedido: lida do corpo
   * de `/auth/login`/`/auth/register`, passada aqui, descartada.
   */
  async function directGrant(email: string, password: string, scope = DIRECT_GRANT_SCOPE) {
    try {
      return await client.genericGrantRequest(
        oidcConfig,
        'password',
        { username: email, password, scope },
      );
    } catch (error) {
      // Nunca regista a password. Regista só a classe de erro do Keycloak
      // (ex.: "invalid_grant"), útil em diagnóstico e sem PII.
      const reason = error instanceof client.ResponseBodyError ? error.error : 'network_error';
      throw new LoginAttemptFailed(reason);
    }
  }

  // --- POST /auth/register (ADR-0012 D2, D7.3) ---------------------------

  /**
   * Resultado interno do núcleo de registo — normalizado em tempo por
   * `withNormalizedTiming` ANTES de se traduzir em resposta HTTP, e usado
   * SÓ para telemetria/log interno. A resposta HTTP construída a partir de
   * qualquer um destes resultados é LITERALMENTE idêntica em status, corpo
   * **e cabeçalhos** (201, `{ registered: true }`, sem `Set-Cookie`): é o
   * que fecha o oráculo de enumeração de M2 (auditoria da Onda C).
   *
   * `/auth/register` NUNCA estabelece sessão do browser — nem para email
   * novo, nem para email já existente. A correção anterior (fechar C3.1)
   * normalizou status, corpo e tempo, mas deixou o `Set-Cookie: sm_sid`
   * como oráculo residual: email novo autenticava sempre com a password que
   * o próprio requerente definiu, email já existente falhava quase sempre
   * com a password que o requerente arriscou — um cliente HTTP de primeira
   * parte (não sujeito à regra de "forbidden response header" do browser)
   * lê esse cabeçalho em bruto. Registo cria a conta e, quando aplicável,
   * atribui a role; autenticar é sempre um pedido SEPARADO a `POST
   * /auth/login`, que já é indistinguível por desenho e tem o seu próprio
   * limitador — a SPA encadeia os dois pedidos com as credenciais que o
   * utilizador acabou de submeter.
   */
  type RegisterCoreResult = { kind: 'created'; userId: string } | { kind: 'conflict' } | { kind: 'rejected' };

  /**
   * Marca uma falha de infraestrutura (criação ou atribuição de role) já
   * tratada dentro de `registerCore` (log e/ou rollback aplicado). Existe só
   * para que o exterior do bloco temporizado saiba traduzir para 502 — nunca
   * atravessa para o corpo da resposta.
   */
  class RegistrationInfraFailure extends Error {
    constructor() {
      super('registration-infra-failure');
    }
  }

  /**
   * Ponto de extensão: aviso ao TITULAR da conta já existente (nunca ao
   * requerente) de que houve uma tentativa de registo com o email dele —
   * ADR-0012 D7.3 ("o aviso ao titular vai por email, nunca na resposta
   * HTTP"). NÃO implementado: este BFF não tem hoje nenhuma infraestrutura
   * de envio de email (sem SMTP/provider configurado neste módulo). Isto é
   * deliberadamente um ponto de extensão, não um placeholder esquecido — ver
   * o relatório desta tarefa. Quando existir, chamar sem esperar pelo
   * resultado (fire-and-forget), para não introduzir mais um sinal de
   * tempo, e nunca passar a password recebida nem registá-la em log.
   */
  function notifyExistingAccountHolderOfRegistrationAttempt(correlationId: string): void {
    // eslint-disable-next-line no-console
    console.info(
      '[bff] auth.register: tentativa de registo para email já existente — aviso ao titular por implementar',
      { correlationId },
    );
  }

  /**
   * Núcleo do registo — chamado sempre dentro de `withNormalizedTiming`.
   * Email novo e email já registado passam pela MESMA função e produzem o
   * MESMO formato de resultado (usado só para log interno); a diferença de
   * trabalho real (criar utilizador + atribuir role vs. só registar a
   * tentativa na quota do login) é exatamente o que a normalização de tempo
   * no chamador de `registerCore` esconde. Nenhum dos dois ramos autentica
   * nem estabelece sessão — ver o comentário de `RegisterCoreResult`.
   */
  async function registerCore(input: {
    email: string;
    password: string;
    firstName: string;
    lastName: string;
    role: 'CUSTOMER' | 'PROVIDER';
    correlationId: string;
    req: Request;
  }): Promise<RegisterCoreResult> {
    const { email, password, firstName, lastName, role, correlationId, req } = input;

    // Consome a quota do LOGIN para este (ip,email): sem isto o registo seria
    // um segundo canal de força bruta com orçamento próprio. Nos dois ramos,
    // para a quota restante não revelar se o email já existia.
    loginLimiter.check(clientIp(req), email);

    let result: Awaited<ReturnType<KeycloakAdminClient['createUser']>>;
    try {
      result = await adminClient.createUser({ email, password, firstName, lastName });
    } catch (error) {
      if (!(error instanceof KeycloakAdminError) || error.status !== 400) throw error;
      // Para um email existente o Keycloak responde 409 ANTES de validar o
      // resto; para um novo, 400. Mostrar o 400 distinguia os dois sem criar
      // conta. Responde-se o mesmo 201; o login seguinte falha com o texto
      // neutro. As regras conhecidas já foram validadas antes de chegar aqui.
      // eslint-disable-next-line no-console
      console.warn('[bff] auth.register: dados recusados pelo Keycloak', { correlationId });
      return { kind: 'rejected' };
    }

    if (result.outcome === 'conflict') {
      // O email já tem conta. Nunca se devolve isso ao chamador (409 seria
      // o oráculo que esta tarefa fecha) — o aviso vai para o titular, por
      // email, nunca na resposta HTTP.
      notifyExistingAccountHolderOfRegistrationAttempt(correlationId);
      // Nunca se chama `directGrant` aqui, nem para "confirmar" a password.
      return { kind: 'conflict' };
    }

    const created = { id: result.id };

    try {
      await adminClient.assignRealmRole(created.id, role);
    } catch (error) {
      // ROLLBACK: uma conta sem role é pior que inexistente (ADR-0012 D2).
      const deleted = await adminClient.deleteUser(created.id).catch(() => false);
      if (!deleted) {
        // O apagar também falhou — regista o órfão de forma correlacionável,
        // NUNCA com PII (nem email, nem nome): só o id opaco do Keycloak e o
        // correlation_id.
        // eslint-disable-next-line no-console
        console.error('[bff] auth.register: utilizador órfão sem role e sem rollback', {
          correlationId,
          keycloakUserId: created.id,
        });
      } else {
        // eslint-disable-next-line no-console
        console.warn('[bff] auth.register: atribuição de role falhou, rollback aplicado', {
          correlationId,
          keycloakUserId: created.id,
          error: error instanceof KeycloakAdminError ? error.status : undefined,
        });
      }
      throw new RegistrationInfraFailure();
    }

    return { kind: 'created', userId: created.id };
  }

  async function handleRegister(req: Request, res: Response): Promise<void> {
    const correlationId = randomUUID();
    const body = (req.body ?? {}) as Record<string, unknown>;
    const email = typeof body.email === 'string' ? body.email.trim() : '';
    const password = typeof body.password === 'string' ? body.password : '';
    const name = typeof body.name === 'string' ? body.name.trim() : '';
    const role = body.role;

    const fieldErrors: string[] = [];
    if (email.length > MAX_EMAIL_LENGTH || !EMAIL_RE.test(email)) fieldErrors.push('email');
    if (!isNonEmptyString(name) || !NAME_RE.test(name)) fieldErrors.push('name');
    if (!isAllowedRealmRole(role)) fieldErrors.push('role');
    if (fieldErrors.length > 0) {
      sendProblem(res, 400, 'invalid-registration', 'Dados de registo inválidos.', undefined, {
        invalidFields: fieldErrors,
      });
      return;
    }
    if (!isAllowedRealmRole(role)) {
      // Inalcançável — `fieldErrors` já teria capturado isto acima. Guarda
      // redundante só para o TypeScript estreitar o tipo de `role` daqui em
      // diante, sem `as`.
      sendProblem(res, 400, 'invalid-registration', 'Dados de registo inválidos.');
      return;
    }

    const passwordViolations = validatePassword(password, email);
    if (passwordViolations.length > 0) {
      sendProblem(
        res,
        400,
        'weak-password',
        'A password não cumpre a política de segurança.',
        passwordViolations.map((v) => v.message).join(' '),
        { errors: passwordViolations },
      );
      return;
    }

    let rate = registerLimiter.check(clientIp(req), email);
    // Janela longa: 20/min por IP seriam 28 800 contas por dia (ADR-0021 D3).
    if (rate.allowed) rate = registerPerDay.consume(`ip:${clientIp(req)}`);
    if (!rate.allowed) {
      res.setHeader('Retry-After', Math.ceil(rate.retryAfterMs / 1000).toString());
      sendProblem(res, 429, 'too-many-requests', 'Demasiados pedidos de registo. Tenta novamente mais tarde.');
      return;
    }

    const { firstName, lastName } = splitName(name);

    try {
      const outcome = await withNormalizedTiming(
        () => registerCore({ email, password, firstName, lastName, role, correlationId, req }),
        config.registerTiming,
        {
          onEscapeValve: ({ elapsedMs }) => {
            // eslint-disable-next-line no-console
            console.warn('[bff] auth.register: válvula de escape do prazo fixo acionada (IdP lento?)', {
              correlationId,
              elapsedMs,
            });
          },
        },
        correlationId,
      );

      // Resposta LITERALMENTE idêntica nos dois casos — status, corpo E
      // cabeçalhos, `Set-Cookie` incluído. `outcome.kind` (`'created'` vs.
      // `'conflict'`) já foi absorvido pela normalização de tempo acima;
      // aqui serve só para o `void` explícito — nunca chega perto da
      // resposta HTTP. `/auth/register` não define cookie de sessão em
      // nenhum ramo: um cliente HTTP de primeira parte (não sujeito à
      // regra de "forbidden response header" do browser, que só protege
      // contra leitura CROSS-SITE) conseguia ler `Set-Cookie` em bruto e
      // usar a sua presença/ausência como oráculo de enumeração — a mesma
      // classe de defeito que motivou fechar C3.1 no corpo, agora fechada
      // também no cabeçalho. Quem quer entrar a seguir ao registo chama
      // `POST /auth/login` com as mesmas credenciais — já indistinguível
      // por desenho, com o seu próprio limitador.
      void outcome;
      res.status(201).json({ registered: true });
    } catch (error) {
      if (error instanceof RegistrationInfraFailure) {
        sendProblem(res, 502, 'upstream-unavailable', 'Não foi possível concluir o registo. Tenta novamente.');
        return;
      }
      // eslint-disable-next-line no-console
      console.error('[bff] auth.register: falha a criar utilizador no Keycloak', {
        correlationId,
        status: error instanceof KeycloakAdminError ? error.status : undefined,
      });
      sendProblem(res, 502, 'upstream-unavailable', 'Não foi possível concluir o registo. Tenta novamente.');
    }
  }

  router.post('/register', handleRegister);

  // --- POST /auth/login (ADR-0012 D3, D7) --------------------------------

  /**
   * Valida, limita e autentica; `succeed` recebe os tokens e constrói a
   * resposta (cookie de sessão no web, tokens na app). As falhas são
   * idênticas nos dois canais.
   */
  async function handleLogin(
    req: Request,
    res: Response,
    scope: string,
    succeed: (tokens: Awaited<ReturnType<typeof directGrant>>) => void | Promise<void>,
  ): Promise<void> {
    const correlationId = randomUUID();
    const body = (req.body ?? {}) as Record<string, unknown>;
    const email = typeof body.email === 'string' ? body.email.trim() : '';
    const password = typeof body.password === 'string' ? body.password : '';

    if (!isNonEmptyString(email) || email.length > MAX_EMAIL_LENGTH || !isNonEmptyString(password)) {
      sendProblem(res, 400, 'invalid-login', 'Email e password são obrigatórios.');
      return;
    }

    // Rate limiting ANTES de contactar o Keycloak (ADR-0012 D7.1) — o
    // Keycloak só vê o IP do BFF com Direct Access Grant, por isso a
    // proteção real tem de estar aqui. IP primeiro: um atacante que
    // percorre muitos emails esgota a SUA quota antes de gastar a de
    // nenhuma vítima.
    const rate = loginLimiter.check(clientIp(req), email);
    if (!rate.allowed) {
      res.setHeader('Retry-After', Math.ceil(rate.retryAfterMs / 1000).toString());
      sendProblem(res, 429, 'too-many-requests', 'Demasiadas tentativas de login. Tenta novamente mais tarde.');
      return;
    }

    try {
      const tokens = await withNormalizedTiming(
        () => directGrant(email, password, scope),
        config.loginTiming,
        {
          onEscapeValve: ({ elapsedMs }) => {
            // eslint-disable-next-line no-console
            console.warn('[bff] auth.login: válvula de escape do prazo fixo acionada (IdP lento?)', {
              correlationId,
              elapsedMs,
            });
          },
        },
        correlationId,
      );
      await succeed(tokens);
    } catch (error) {
      // Resposta IDÊNTICA em corpo e em código de estado, seja "conta
      // inexistente" ou "password errada" — o `withNormalizedTiming` já
      // garantiu que também o tempo de resposta é indistinguível
      // (ADR-0012 D7.3/D7.4). O motivo real só vai para o log, sem PII.
      const reason = error instanceof LoginAttemptFailed ? error.reason : 'unknown';
      // eslint-disable-next-line no-console
      console.info('[bff] auth.login: tentativa falhada', { correlationId, reason });
      sendProblem(res, 401, 'invalid-credentials', 'Credenciais inválidas.');
    }
  }

  router.post('/login', (req, res) =>
    handleLogin(req, res, DIRECT_GRANT_SCOPE, (tokens) => {
      const session = sessions.create({
        accessToken: tokens.access_token,
        refreshToken: tokens.refresh_token,
        idToken: tokens.id_token,
        expiresInSeconds: tokens.expiresIn() ?? 300,
      });
      setSessionCookie(res, config, session.id);
      res.status(200).json({ authenticated: true, user: publicUser(session) });
    }),
  );

  // --- POST /auth/logout (ADR-0012 D3) -----------------------------------
  //
  // Contrato NOVO: 204 sem corpo, nunca `logoutUrl` — o site deixou de
  // navegar para o Keycloak porque o utilizador nunca o vê (D1). Perde-se o
  // fim de sessão SSO no Keycloak (cookie `KEYCLOAK_IDENTITY` residual até
  // `ssoSessionIdleTimeout`); consequência aceite conscientemente (D3).

  router.post('/logout', async (req, res) => {
    const sessionId = readCookie(req, SESSION_COOKIE);
    const session = sessionId ? sessions.get(sessionId) : undefined;

    clearSessionCookie(res, config);
    if (!session) {
      res.status(204).end();
      return;
    }

    sessions.destroy(session.id);

    if (session.refreshToken) {
      // Best-effort: revogar o refresh token no Keycloak. Se falhar, a sessão
      // do BFF já está destruída de qualquer forma.
      await client.tokenRevocation(oidcConfig, session.refreshToken).catch(() => undefined);
    }

    res.status(204).end();
  });

  // --- Fluxo de regresso Authorization Code + PKCE (ADR-0012 D1/D10) -----
  //
  // Só existe se `config.legacyOidcFlow.enabled` for `true` (omissão:
  // `false`). Nunca reativável por cabeçalho nem parâmetro de pedido — é
  // decidido inteiramente no arranque do processo, a partir de
  // `LEGACY_OIDC_FLOW_ENABLED` (config.ts). Com a flag desligada, `GET
  // /auth/login` e `GET /auth/callback` simplesmente não existem (404) — o
  // `POST /auth/login` acima não colide, são métodos diferentes na mesma
  // rota.
  if (config.legacyOidcFlow.enabled) {
    router.get('/login', (req, res) => {
      const codeVerifier = client.randomPKCECodeVerifier();
      const state = client.randomState();
      const nonce = client.randomNonce();
      const returnTo = sanitizeReturnTo(req.query.returnTo);

      client
        .calculatePKCECodeChallenge(codeVerifier)
        .then((codeChallenge) => {
          const transit: OidcTransitPayload = { state, nonce, codeVerifier, returnTo };
          setOidcTransitCookie(res, config, signPayload(transit, config.cookies.signingSecret));

          const authorizationUrl = client.buildAuthorizationUrl(oidcConfig, {
            redirect_uri: redirectUri,
            scope: SCOPE,
            code_challenge: codeChallenge,
            code_challenge_method: 'S256',
            state,
            nonce,
          });
          res.redirect(authorizationUrl.toString());
        })
        .catch(() => {
          sendProblem(res, 502, 'upstream-unavailable', 'Não foi possível iniciar o login com o Keycloak.');
        });
    });

    router.get('/callback', async (req, res) => {
      const transitCookie = readCookie(req, OIDC_TRANSIT_COOKIE);
      const transit = transitCookie
        ? verifyPayload<OidcTransitPayload>(transitCookie, config.cookies.signingSecret)
        : undefined;

      if (!transit) {
        clearOidcTransitCookie(res, config);
        res.redirect(`${config.appOrigin}/login?error=callback_expired`);
        return;
      }

      clearOidcTransitCookie(res, config);

      try {
        const currentUrl = new URL(req.originalUrl, config.bffOrigin);
        const tokens = await client.authorizationCodeGrant(oidcConfig, currentUrl, {
          pkceCodeVerifier: transit.codeVerifier,
          expectedState: transit.state,
          expectedNonce: transit.nonce,
        });

        const session = sessions.create({
          accessToken: tokens.access_token,
          refreshToken: tokens.refresh_token,
          idToken: tokens.id_token,
          expiresInSeconds: tokens.expiresIn() ?? 300,
        });

        setSessionCookie(res, config, session.id);
        res.redirect(`${config.appOrigin}${transit.returnTo}`);
      } catch {
        res.redirect(`${config.appOrigin}/login?error=callback_failed`);
      }
    });
  }

  router.get('/me', (req, res) => {
    const sessionId = readCookie(req, SESSION_COOKIE);
    const session = sessionId ? sessions.get(sessionId) : undefined;
    if (!session) {
      res.json({ authenticated: false });
      return;
    }
    res.json({ authenticated: true, user: publicUser(session) });
  });

  const nativeRouter = createNativeAuthRouter({
    config,
    oidcConfig,
    clientIp,
    register: handleRegister,
    login: (req, res, succeed) => handleLogin(req, res, NATIVE_GRANT_SCOPE, succeed),
  });

  return { router, nativeRouter };
}
