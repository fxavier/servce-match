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

Marketplace B2C que liga clientes a prestadores de serviços locais em
**Moçambique** (mercado único desde o ADR-0017). Monetização *single-sided*: o
cliente usa grátis; o **prestador precisa de subscrição ativa** para ser visível e
propor.

**Convenções de mercado** (ADR-0017, ADR-0018):

- **Moeda única `MZN`**: dinheiro sempre em `amountCents` (centavos de metical) +
  `currency`; formatação `pt-MZ` (`MTn`). Nenhum `EUR`.
- **Fuso `Africa/Maputo`** para apresentação e *jobs* de período; armazenamento em
  UTC.
- **Moradas por distrito**: `regionCode` = distrito (P-code OCHA, ex.
  `MOZ.011.001`), `provinceCode` = ISO 3166-2:MZ (ex. `MZ-MPM`), derivada do
  distrito; bairro e ponto de referência em `line1`/`line2`. **Não há código
  postal.** A lista oficial (11 províncias, 161 distritos) está em `GET /v1/regions`.
- **Pagamentos por carteira móvel** via **iMaliWay** (Paytek): *push* USSD para
  M-Pesa, e-Mola ou mKesh, aprovado pelo prestador no telemóvel. Renovação mensal
  por *push*, com 3 dias de graça (secção 11).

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
│  PostgreSQL/PostGIS · Redis (opcional) · MinIO (S3) · iMaliWay        │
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

> **Base de dados criada antes do mercado Moçambique?** Faz reset total
> (`down -v`) e volta a subir. O *seed* de demonstração foi reescrito nas mesmas
> versões (`V900`–`V905`) e há migrações novas (`V23`–`V25`); uma base antiga falha
> a validação do Flyway no arranque.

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

**Portas ocupadas por outro projeto.** Se outro projeto já tiver um PostgreSQL em
`5432` ou um Keycloak em `8081`, o `compose up` falha (ou, pior, o backend liga-se à
base errada). Pára o outro projeto, ou muda a porta no `.env`:

- PostgreSQL: `POSTGRES_PORT=5433` **e** o `DB_URL` do backend
  (`jdbc:postgresql://localhost:5433/servimatch`).
- Keycloak: `KEYCLOAK_PORT=8082` **e** `KEYCLOAK_ISSUER_URI`/`KEYCLOAK_JWK_SET_URI`
  no backend e no BFF (`web/bff/.env`). O `iss` dos tokens inclui a porta: se não
  coincidir com o `issuer-uri` configurado, o backend responde `401`.

Confirma com `docker ps` quem está em cada porta antes de mexer.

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

**Seed de demonstração** (`db/seed/**`, dev-only, ADR-0013): prestadores, pedidos,
propostas (1 500–15 000 MZN), conversas e avaliações em **Maputo** (KaMpfumo,
KaMaxaqueni, KaMubukwana), **Matola**, **Beira**, **Nampula** e **Chimoio**, com
coordenadas reais de distrito. Empresas inventadas; telefones fictícios
`+258 84 000 00xx`. Nada disto chega a produção.

**Migrações novas sobre uma base semeada**: o *seed* usa `V900`–`V905`, por isso
toda a migração nova em `db/migration` tem número inferior. Os perfis `local` e
`dev` ativam `spring.flyway.out-of-order` (só eles; em `prod` fica desligado), e a
migração nova aplica-se sozinha no arranque. Bases criadas antes desta correção
não precisam de ação. O reset total continua a ser `down -v` (ADR-0013, D8).

**Planos** (valores iniciais da migração; depois geridos pelo administrador):
Starter 500 MZN, Professional 1 200 MZN, Premium 2 500 MZN por mês.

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

Páginas úteis para testar o mercado (com o seed e os utilizadores fixture):

- `/pro/subscricao` — subscrição do prestador (*checkout* por *push*, número
  pagador, não-renovação).
- `/admin/planos` — consola de planos (ADR-0019): preço (mínimo 10 MT), nome,
  limites, *ranking boost* (0–100), selo e ativo. Só `ADMIN`; cada alteração fica no
  registo de auditoria. Um preço novo só se aplica a subscrições novas.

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

**Limitações conhecidas em desenvolvimento local:**

- **Login.** O *redirect* OIDC por omissão é um App Link HTTPS
  (`https://app.servimatch.pt/oauth2redirect`, ADR-0009), que só funciona com o
  domínio associado publicado. Localmente o login no Keycloak conclui no browser mas
  não regressa à app. Para testar, passa um *redirect* registado no cliente
  `servimatch-mobile` do realm:
  ```bash
  flutter run --dart-define=OIDC_REDIRECT_URI=pt.servimatch.app:/oauth2redirect
  ```
  Num dispositivo físico passa também `API_BASE_URL` e `OIDC_ISSUER` com o IP da
  máquina de desenvolvimento (o emulador Android usa `10.0.2.2` por omissão).
- **Subscrição.** O *checkout* de subscrição (*push* iMaliWay) **ainda não está
  implementado na app móvel**; usa o web (`/pro/subscricao`).

---

## 8. Autenticação e obter um token de teste

O realm `servimatch` traz **4 utilizadores fixture (dev-only)** — cliente,
prestador com subscrição, prestador **sem subscrição** (para testar o *gating*,
ADR-0011) e administrador. Nomes de utilizador, credenciais e UUID estão em
**`infra/README.md`** (secção de utilizadores fixture); este guia não as repete.

Para obter um `access_token` por linha de comandos (chamar o backend em `:8080`
com `curl`/Postman durante o desenvolvimento) usa o cliente dedicado
**`servimatch-local-test`**, exatamente como descrito em `infra/README.md`. Com o
token numa variável `TOKEN`:

```bash
curl -s http://localhost:8080/v1/providers/me -H "Authorization: Bearer $TOKEN" | jq
```

`GET /v1/regions` é público (sem token) e devolve uma lista de províncias, cada uma
com os seus distritos:

```bash
curl -s http://localhost:8080/v1/regions | jq '.[0]'
```

> O *password grant* do `servimatch-local-test` é **só para debug local**. Os
> clientes reais **não** o usam: a SPA autentica pelo BFF (cookie HttpOnly) e o
> mobile por RFC 8252 (`directAccessGrantsEnabled=false` nos clientes
> `servimatch-web` e `servimatch-mobile`). Ver `CLAUDE.md §4`.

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
| Território | `GET /regions` (províncias e distritos) |
| Subscrições | `GET /subscription-plans`, `POST/GET /subscriptions`, `GET /subscriptions/me`, `POST /subscriptions/me/payments` (pagar agora), `PUT /subscriptions/me/payer` (número pagador), `POST/DELETE /subscriptions/me/non-renewal` |
| Pagamentos | `POST /webhooks/payments/{gateway}` (iMaliWay; HMAC + *timestamp*, idempotente) |
| Categorias | `GET /categories` |
| Uploads | `POST /uploads` (magic bytes; URL assinado) |
| Notificações | `POST/DELETE /device-tokens` |
| Versão da app | `GET /app/version-status` (force-update) |
| Admin | `PATCH /admin/providers/{id}/approval`, `GET /admin/subscription-plans`, `PUT /admin/subscription-plans/{code}` (ROLE_ADMIN) |

Convenções transversais: erros RFC 9457 (Problem Details), dinheiro em
`amountCents` + `currency` (`MZN`), paginação por cursor
`{ items, page: { nextCursor } }`, escritas não idempotentes aceitam
`Idempotency-Key`. Campos inteiros rejeitam qualquer parte fracionária, incluindo
`1000.0` (ADR-0018, D31).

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
- **Pagamentos (iMaliWay, ADR-0018)**: `IMALIWAY_BASE_URL`, `IMALIWAY_CLIENT_ID`,
  `IMALIWAY_API_KEY`, `IMALIWAY_PUBLIC_KEY`, `IMALIWAY_STORE_ACCOUNT`,
  `IMALIWAY_WEBHOOK_SECRET` (crítico), `IMALIWAY_PUSH_TTL` (omissão e teto 15 min),
  `IMALIWAY_WEBHOOK_TOLERANCE`, `IMALIWAY_HTTP_TIMEOUT`,
  `SERVIMATCH_PAYMENTS_RECONCILIATION_CRON` (omissão a cada 10 min)

O `KEYCLOAK_BFF_CLIENT_SECRET` e o *service account* do BFF são material crítico:
fora do repositório, rotação definida, nunca `realm-admin` (`CLAUDE.md §4`).

**Pagamentos em local.** As credenciais iMaliWay vêm **vazias** no `.env.example`
e as de sandbox ainda não existem (pedidas à Paytek). Sem elas o adaptador fica
**desligado**: cada cobrança termina como inalcançável (`not configured`) e todos
os webhooks são rejeitados. O resto do sistema funciona — os prestadores do seed já
têm subscrição ativa. O iMaliWay **não é ativado em produção** antes de haver
capturas do sandbox (ADR-0016, ADR-0018).

**Ciclo de renovação**, para interpretar o que se vê na API: no fim do período é
enviado um *push* e a subscrição passa a `PAST_DUE` com `graceEndsAt` = fim do
período + 3 dias; o prestador continua visível até `graceEndsAt`. Um pagamento é
ainda aceite até 15 min depois; o cancelamento só é consolidado cerca de 30 min
mais tarde. Entretanto a API pode mostrar `PAST_DUE` com `graceEndsAt` no passado —
os clientes tratam-no como graça terminada. O número pagador (`payerMsisdn`, E.164
`+258 8[2-7]XXXXXXX`) sai sempre mascarado e nunca aparece em log.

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
| Flyway falha a validação no arranque (*checksum mismatch* ou migração resolvida não aplicada) | base de dados criada antes do mercado Moçambique. `down -v` e volta a subir (secção 3). |
| `compose up` falha com "port is already allocated", ou o backend liga-se a outra base | outro projeto ocupa `5432`/`8081`. Pára-o ou muda `POSTGRES_PORT`/`KEYCLOAK_PORT` no `.env` e os URL dependentes (secção 4). |
| Pagamento fica pendente / "not configured" nos logs | credenciais iMaliWay vazias (esperado em local, secção 11). |
| `400` ao criar pedido ou zona com `regionCode` | o distrito tem de existir em `GET /v1/regions`; `provinceCode`, se enviado, tem de ser o do distrito. Não há `postalCode`. |
| `422` ao acrescentar categorias/zonas no perfil do prestador | limite do plano: só se aplica a adições; sem subscrição paga valem os limites do plano ativo mais restritivo (ADR-0019). |
| Login mobile não regressa à app | *redirect* App Link sem domínio associado; usa `--dart-define=OIDC_REDIRECT_URI=…` (secção 7). |

---

*Fontes de verdade, por ordem: `docs/api/openapi.yaml` (contrato) ·
`docs/adr/` (decisões) · `docs/ARQUITETURA.md` (especificação) · `CLAUDE.md`
(regras de execução). Em conflito, o ADR vence — não implementes contra um ADR;
escreve um novo (skill `adr-madr`).*
