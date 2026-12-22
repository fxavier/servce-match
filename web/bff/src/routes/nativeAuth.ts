import express, { Router, type Request, type Response } from 'express';
import * as client from 'openid-client';
import type { Config } from '../config.js';
import { decodeJwtPayload, type KeycloakAccessTokenClaims } from '../jwt.js';
import { sendProblem } from '../problemDetails.js';
import { FixedWindowRateLimiter } from '../rateLimit.js';

type Tokens = client.TokenEndpointResponse & client.TokenEndpointResponseHelpers;

interface NativeAuthDeps {
  config: Config;
  oidcConfig: client.Configuration;
  clientIp: (req: Request) => string;
  register: (req: Request, res: Response) => Promise<void>;
  login: (req: Request, res: Response, succeed: (tokens: Tokens) => Promise<void>) => Promise<void>;
}

/** Renovações por minuto e IP: folgado para um IP partilhado, trava uma inundação ao Keycloak. */
const SESSION_CALLS_PER_IP = 300;

/**
 * Registo e sessão da app móvel (ADR-0021; contrato em
 * `docs/api/bff-native.yaml`). Únicas rotas do BFF que devolvem tokens, e por
 * isso nunca respondem a um browser.
 *
 * O refresh token pertence ao client confidencial `servimatch-bff`: a app não
 * o consegue usar sozinha, renova e revoga por aqui.
 */
export function createNativeAuthRouter({ config, oidcConfig, clientIp, register, login }: NativeAuthDeps): Router {
  const router = Router();
  const sessionLimiter = new FixedWindowRateLimiter(60_000, SESSION_CALLS_PER_IP);

  /** Best-effort: em falha, a sessão acaba por expirar no Keycloak. */
  const revoke = (refreshToken: string) => client.tokenRevocation(oidcConfig, refreshToken).catch(() => undefined);

  async function sendTokens(res: Response, tokens: Tokens): Promise<void> {
    // `ADMIN` não existe na app (ADR-0021 D2): um token de administração não
    // pode ficar num telefone. Só se chega aqui com a password certa, por
    // isso a resposta não serve para enumerar contas.
    const claims = decodeJwtPayload<KeycloakAccessTokenClaims>(tokens.access_token);
    if (claims.realm_access?.roles?.includes('ADMIN')) {
      if (tokens.refresh_token) await revoke(tokens.refresh_token);
      sendProblem(res, 403, 'account-not-allowed', 'Esta conta não pode ser usada na app.');
      return;
    }
    res.status(200).json({
      accessToken: tokens.access_token,
      refreshToken: tokens.refresh_token,
      expiresIn: tokens.expiresIn() ?? 300,
    });
  }

  router.use((req, res, next) => {
    res.setHeader('Cache-Control', 'no-store');
    // Os browsers põem estes cabeçalhos e um site não os consegue retirar.
    // Isto NÃO autentica a app: um script omite-os.
    if (req.header('origin') !== undefined || req.header('sec-fetch-site') !== undefined) {
      sendProblem(res, 403, 'browser-not-allowed', 'Esta rota não aceita pedidos de browsers.');
      return;
    }
    if (req.method === 'POST' && !req.is('application/json')) {
      sendProblem(res, 415, 'unsupported-media-type', 'O corpo tem de ser application/json.');
      return;
    }
    next();
  });
  // Só fecha a entrada. Renovar e revogar continuam: desligá-los expulsava
  // todos os utilizadores e impedia o logout (ADR-0021 D4).
  router.use(['/register', '/login'], (_req, res, next) => {
    if (config.nativeAuth.enabled) next();
    else sendProblem(res, 503, 'native-auth-disabled', 'O registo na app está indisponível de momento.');
  });
  router.use(express.json({ limit: '16kb' }));

  router.post('/register', register);

  router.post('/login', (req, res) => login(req, res, (tokens) => sendTokens(res, tokens)));

  /** Lê o refresh token e aplica o limite; responde e devolve `undefined` se o pedido não serve. */
  function readRefreshToken(req: Request, res: Response): string | undefined {
    const rate = sessionLimiter.consume(clientIp(req));
    if (!rate.allowed) {
      res.setHeader('Retry-After', Math.ceil(rate.retryAfterMs / 1000).toString());
      sendProblem(res, 429, 'too-many-requests', 'Demasiados pedidos. Tenta novamente mais tarde.');
      return undefined;
    }
    const token = (req.body as Record<string, unknown> | undefined)?.refreshToken;
    if (typeof token !== 'string' || token.length === 0) {
      sendProblem(res, 400, 'invalid-request', 'Falta o refreshToken.');
      return undefined;
    }
    return token;
  }

  router.post('/refresh', async (req, res) => {
    const refreshToken = readRefreshToken(req, res);
    if (!refreshToken) return;
    try {
      await sendTokens(res, await client.refreshTokenGrant(oidcConfig, refreshToken));
    } catch (error) {
      // Só `invalid_grant` significa sessão terminada. Uma falha do IdP não
      // pode fazer a app deitar fora uma sessão válida.
      if (error instanceof client.ResponseBodyError && error.error === 'invalid_grant') {
        sendProblem(res, 401, 'session-expired', 'A sessão expirou.');
        return;
      }
      sendProblem(res, 502, 'upstream-unavailable', 'Não foi possível renovar a sessão. Tenta novamente.');
    }
  });

  router.post('/logout', async (req, res) => {
    const refreshToken = readRefreshToken(req, res);
    if (!refreshToken) return;
    await revoke(refreshToken);
    res.status(204).end();
  });

  // Erros do parser (JSON inválido, corpo grande): nunca ecoar o corpo, que
  // pode conter a password.
  router.use((error: unknown, _req: Request, res: Response, next: express.NextFunction) => {
    if (res.headersSent) {
      next(error);
      return;
    }
    const status = (error as { status?: number }).status;
    if (status === 413) sendProblem(res, 413, 'payload-too-large', 'Pedido demasiado grande.');
    else if (status === 400) sendProblem(res, 400, 'invalid-request', 'JSON inválido.');
    else sendProblem(res, 500, 'internal-error', 'Erro inesperado.');
  });

  return router;
}
