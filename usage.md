# ServiMatch — Guia de Utilização do Sistema

Guia **operacional** de ponta a ponta: como pôr o sistema a correr localmente,
correr cada componente, autenticar, testar e resolver problemas comuns.

- **Arquitetura e decisões**: `docs/ARQUITETURA.md`, `docs/adr/`.
- **Regras para agentes, ownership e comandos-resumo**: `CLAUDE.md`.
- **Ambiente local em detalhe** (portas, fixtures, reset): `infra/README.md`.
- **Contrato de API**: `docs/api/openapi.yaml` (OpenAPI 3.1) — fonte de verdade
  única, partilhada por web e mobile.

---

## 1. Panorama

Marketplace B2C que liga clientes a prestadores de serviços locais em Portugal.
Monetização *single-sided*: o cliente usa grátis; o **prestador precisa de
subscrição ativa** para ser visível e propor.

Quatro componentes, uma API REST partilhada:

```
┌─────────────┐     ┌─────────────┐        ┌──────────────────────────┐
│  web/site   │     │   mobile    │        │        Keycloak          │
│ SPA (React) │     │  (Flutter)  │        │  IdP único (OAuth2/OIDC) │
└──────┬──────┘     └──────┬──────┘        └───────────┬──────────────┘
       │ cookie HttpOnly   │ RFC 8252 / AppAuth        │ valida JWT
┌──────┴──────┐            │                           │
│   web/bff   │ guarda tokens (nunca no browser)       │
│  (Express)  │            │                           │
└──────┬──────┘            │                           │
       │ Bearer JWT        │ Bearer JWT                │
┌──────┴────────────────────┴───────────────────────────┴──────────────┐
│  backend — Spring Boot + Spring Modulith (OAuth2 Resource Server)     │
│  PostgreSQL/PostGIS · Redis (opcional) · MinIO (S3) · Stripe/Eupago   │
└───────────────────────────────────────────────────────────────────────┘
```

**Invariante central** (ADR-0002, 0009, 0012): o backend **só valida** tokens,
nunca os emite nem faz hash de passwords. O browser **nunca** vê `access_token`/
`refresh_token` — o BFF guarda-os e fala com o backend por Bearer. Ver as
invariantes de segurança em `CLAUDE.md §4` antes de tocar em auth.

---

## 2. Pré-requisitos

| Ferramenta | Versão | Usada por |
|---|---|---|
| Docker + Compose | recente | ambiente local (postgres, keycloak, minio, redis) |
| Java (JDK) | **21** (LTS) | backend |
| Maven | 3.9+ (sem wrapper — `mvn` do sistema) | backend |
| Node.js | **≥ 20** | web (site + bff) |
| Flutter SDK | **3.32.x** (Dart `^3.7.2`) | mobile |
| `jq`, `curl` | qualquer | obter tokens de teste |

---

## 3. Arranque rápido (end-to-end)

A partir da **raiz do repositório**:

```bash
# 1. Configuração — copia o exemplo (é só para dev local; nunca commitar .env)
cp .env.example .env

# 2. Infraestrutura — postgres/postgis, keycloak (realm importado), minio
docker compose -f infra/docker-compose.yml --env-file .env up -d

# 3. Espera o Keycloak ficar 'healthy' (~30-60s: importa o realm)
docker compose -f infra/docker-compose.yml --env-file .env ps

# 4. Verificação rápida
curl -s http://localhost:8081/realms/servimatch/.well-known/openid-configuration | jq .issuer
```

Com a infra de pé, arranca o que precisares (secções 5–7). Redis só é preciso em
multi-instância (ADR-0006) — em single-instância o backend usa memória local:

```bash
docker compose -f infra/docker-compose.yml --env-file .env --profile redis up -d
```

**Parar** (preserva dados): `docker compose -f infra/docker-compose.yml --env-file .env down`
**Reset total** (apaga volumes): acrescenta `-v`.

---

## 4. Portas e serviços

| Componente | Porta | Notas |
|---|---|---|
| PostgreSQL + PostGIS | `5432` | aloja também a BD `keycloak` |
| Keycloak | `8081` | realm `servimatch` importado no arranque |
| MinIO (API / consola) | `9000` / `9001` | bucket `servimatch-uploads` (privado) |
| Redis | `6379` | só com `--profile redis` |
| Backend (Spring Boot) | `8080` | `SERVER_PORT`; health em `/actuator/health` |
| Web BFF (Express) | `4000` | `PORT`; expõe `/auth`, `/api`, `/healthz` |
| Web SPA (Vite) | `5173` | dev; faz proxy de `/api` e `/auth` → BFF |

---

## 5. Backend (Spring Boot + Spring Modulith)

```bash
cd backend

# Correr localmente (perfil 'local' → inclui seed de demonstração, ADR-0013)
mvn spring-boot:run -Dspring-boot.run.profiles=local

# Build + todos os testes (o que a CI corre)
mvn -B -ntp verify

# Empacotar (o jar de produção NÃO contém db/seed — ADR-0013)
mvn -B -ntp package
```

Perfis (`application-<perfil>.yml`): `local` (dev, com seed), `dev`, `prod`,
`multi-instance`. O arranque **aborta** se as *locations* efetivas do Flyway
incluírem `db/seed` sem `local`/`dev` ativo — barreira de segurança, não só
configuração.

**Testes** (Testcontainers sobe PostGIS/Keycloak/Redis/MinIO reais):

```bash
mvn test -Dtest=ProviderApprovalTest                 # uma classe
mvn test -Dtest=ProviderApprovalTest#approvesProvider # um método
mvn test -Dtest='*ModularityTests,*ApplicationModules*' -DfailIfNoTests=false  # fronteiras
```

A verificação de fronteiras Spring Modulith (`ApplicationModules.verify()`) é
**obrigatória** — a CI falha se não houver teste que a exerça.

---

## 6. Web (SPA + BFF)

npm **workspaces** a partir de `web/`. O BFF (`bff/`) guarda os tokens; a SPA
(`site/`) nunca os vê.

```bash
cd web
npm ci

# Dois processos (terminais separados):
npm run dev:bff    # BFF em :4000
npm run dev:site   # SPA em :5173 (proxy de /api e /auth → :4000)

# Qualidade
npm run lint       # eslint --max-warnings 0 (site + bff)
npm run typecheck
npm test           # vitest (site + bff)
npm test --workspace site -- src/x.test.ts   # um ficheiro
npm run test:e2e   # Playwright (web/e2e)
npm run build      # produção (site + bff)

# Regenerar tipos TS a partir do contrato — NUNCA editar à mão
npm run generate:api
```

O BFF precisa do backend (`:8080`) e do Keycloak (`:8081`) de pé para o fluxo de
login funcionar.

---

## 7. Mobile (Flutter)

App única, UX adaptada por *role* (Cliente/Prestador após login). Auth nativa por
RFC 8252 (AppAuth) — **nunca** webview embebido.

```bash
cd mobile
flutter pub get
flutter run                                              # dispositivo/emulador ligado

flutter analyze --fatal-infos                            # a CI usa --fatal-infos
flutter test                                             # todos
flutter test test/widget_test.dart                       # um ficheiro

# Regenerar cliente de rede / código gerado (do OpenAPI e Riverpod)
dart run build_runner build --delete-conflicting-outputs
```

Stack: Riverpod (estado), go_router (navegação), cliente de rede gerado do
contrato. Detalhe em `mobile/README.md` e na skill `flutter-feature-slice`.

---

## 8. Autenticação e obter um token de teste

O realm `servimatch` traz **4 utilizadores fixture (dev-only)**, todos com
password `DevLocal#2026`:

| Username | Role | Nota |
|---|---|---|
| `customer.test@servimatch.pt` | CUSTOMER | |
| `provider.test@servimatch.pt` | PROVIDER | estado de subscrição = o que o seed atribuir |
| `provider.trial@servimatch.pt` | PROVIDER | **sem subscrição ativa** (testar gating, ADR-0011) |
| `admin.test@servimatch.pt` | ADMIN | moderação (`/v1/admin/**`) |

Obter um `access_token` diretamente do Keycloak (para chamar o backend em
`:8080` com `curl`/Postman durante o desenvolvimento):

```bash
TOKEN=$(curl -s -X POST \
  http://localhost:8081/realms/servimatch/protocol/openid-connect/token \
  -d grant_type=password \
  -d client_id=servimatch-web \
  -d username=provider.test@servimatch.pt \
  -d password='DevLocal#2026' | jq -r .access_token)

curl -s http://localhost:8080/v1/providers/me -H "Authorization: Bearer $TOKEN" | jq
```

> Este atalho por `password` grant é **só para debug local**. Os clientes reais
> **não** o usam: a SPA autentica pelo BFF (cookie HttpOnly) e o mobile por
> RFC 8252 (`directAccessGrantsEnabled=false` nos clientes `servimatch-web` e
> `servimatch-mobile`). Ver `CLAUDE.md §4`.

---

## 9. Fluxo contract-first (regra de ouro)

`docs/api/openapi.yaml` é o **único** ponto de acordo. Nunca inferir a API do
código de outro cliente.

1. Mudança de API → **só** o agente `api-contract` edita o `openapi.yaml`.
2. Validar: `npx @redocly/cli lint docs/api/openapi.yaml`.
3. Consumidores **regeneram** o cliente (não editam gerado):
   - web: `npm run generate:api` (→ `web/site/src/api/generated/`)
   - mobile: `dart run build_runner build --delete-conflicting-outputs`
4. Evolução **aditiva**: não remover/renomear campos, não apertar validação, não
   mudar significado de enum publicado (ADR-0008, skill `openapi-contract-first`).

**Endpoints principais** (`/v1`):

| Área | Endpoints |
|---|---|
| Pedidos | `POST/GET /requests`, `.../{id}`, `.../{id}/publish`, `.../{id}/proposals` |
| Propostas | `POST /proposals/{id}/accept`, `GET /proposals/me` |
| Prestadores | `GET/PATCH /providers/me`, `GET /providers/{id}`, `.../{id}/reviews`, `GET /providers/me/requests` |
| Pesquisa | `GET /search/providers` (PostGIS + FTS) |
| Chat | `GET /conversations`, `GET/POST /conversations/{id}/messages` |
| Marcações | `GET /bookings/{id}`, `POST /bookings/{id}/complete` |
| Avaliações | `POST /reviews` |
| Subscrições | `GET /subscription-plans`, `POST/GET /subscriptions`, `GET /subscriptions/me` |
| Pagamentos | `POST /webhooks/payments/{gateway}` (assinado, idempotente) |
| Categorias | `GET /categories` |
| Uploads | `POST /uploads` (magic bytes; URL assinado) |
| Notificações | `POST/DELETE /device-tokens` |
| Versão da app | `GET /app/version-status` (force-update) |
| Admin | `PATCH /admin/providers/{id}/approval` (ROLE_ADMIN) |

Convenções transversais: erros RFC 9457 (Problem Details), dinheiro em
`amountCents` + `currency`, paginação por cursor `{ items, page: { nextCursor } }`,
escritas não idempotentes aceitam `Idempotency-Key`.

---

## 10. Testes — resumo por camada

| Camada | Comando | Stack |
|---|---|---|
| Backend | `mvn -B -ntp verify` | JUnit + Testcontainers (PostGIS/Keycloak/Redis/MinIO) |
| Fronteiras módulos | `mvn test -Dtest='*ModularityTests,*ApplicationModules*'` | Spring Modulith |
| Web unit | `npm test` | Vitest + Testing Library + MSW |
| Web E2E | `npm run test:e2e` | Playwright |
| Mobile | `flutter test` | flutter_test |
| Contrato | `npx @redocly/cli lint docs/api/openapi.yaml` | Redocly |

Regra do repositório: nada é "feito" sem teste no caminho principal **e** pelo
menos um caso de erro. Fixtures não fabricam estado por `INSERT` direto sem um
teste que exercite a **transição** que o produz (ADR-0011 D9, `CLAUDE.md §5`).

---

## 11. Variáveis de ambiente

Chaves em `.env.example` (copiar para `.env`; nunca commitar `.env`). Grupos:

- **Postgres**: `POSTGRES_USER/PASSWORD/DB/PORT`
- **Keycloak**: `KEYCLOAK_PORT`, `KEYCLOAK_ADMIN/…_PASSWORD`, `KEYCLOAK_ISSUER_URI`,
  `KEYCLOAK_JWK_SET_URI`, `KEYCLOAK_AUDIENCE`, `KEYCLOAK_REALM`,
  `KEYCLOAK_{WEB,MOBILE,BFF}_CLIENT_ID`, `KEYCLOAK_BFF_CLIENT_SECRET` (crítico)
- **Redis / MinIO**: `REDIS_PORT`, `MINIO_PORT/CONSOLE_PORT/ROOT_USER/ROOT_PASSWORD/BUCKET_UPLOADS`
- **Observabilidade**: `OTEL_EXPORTER_OTLP_ENDPOINT`, `OTEL_SERVICE_NAME`
- **Pagamentos**: `STRIPE_API_KEY`, `STRIPE_WEBHOOK_SECRET`, `EUPAGO_API_KEY`

O `KEYCLOAK_BFF_CLIENT_SECRET` e o *service account* do BFF são material crítico:
fora do repositório, rotação definida, nunca `realm-admin` (`CLAUDE.md §4`).

---

## 12. Troubleshooting

| Sintoma | Causa provável / solução |
|---|---|
| Backend aborta no arranque a falar de `db/seed` | perfil `local`/`dev` não ativo mas as *locations* do Flyway incluem seed — barreira ADR-0013. Corre com `-Dspring-boot.run.profiles=local`. |
| `401` do backend com token do Keycloak | token expirou, `issuer-uri`/`audience` errados, ou Keycloak ainda não `healthy`. Confirma `curl .../.well-known/openid-configuration`. |
| Login web não funciona | falta o BFF (`:4000`) ou o backend (`:8080`); o Vite só faz proxy — não substitui nenhum dos dois. |
| `docker compose up --wait` sai com erro | `minio-init` fica idle de propósito; usa `up -d` + `ps` para ver healthchecks. |
| `sub` do token não bate com o seed | realm reimportado gerou UUID novo — os fixtures têm `id` fixo; faz reset (`down -v`) e volta a subir. |
| Tipos TS / cliente Dart desalinhados | regeneraste? `npm run generate:api` / `dart run build_runner build`. Gerado nunca se edita à mão. |
| Rate limit inesperado em `/auth/**` | é por IP no BFF antes do Keycloak; `X-Forwarded-For` só é honrado de proxies confiáveis (ADR-0012). |

---

*Fontes de verdade, por ordem: `docs/api/openapi.yaml` (contrato) ·
`docs/adr/` (decisões) · `docs/ARQUITETURA.md` (especificação) · `CLAUDE.md`
(regras de execução). Em conflito, o ADR vence — não implementes contra um ADR;
escreve um novo (skill `adr-madr`).*
