# ServiMatch — Guia do Monorepo (contexto para agentes)

Marketplace B2C que liga clientes a prestadores de serviços locais em Moçambique
(mercado único desde o ADR-0017; pagamentos pelo ADR-0018).
Fonte de verdade da arquitetura: **`docs/ARQUITETURA.md`** e os **ADR** em `docs/adr/`.
Contrato de API: **`docs/api/openapi.yaml`** (OpenAPI 3.1).

Antes de escrever qualquer código, lê o ADR relevante. Se a tua alteração
contradiz um ADR, **não a implementes**: escreve um novo ADR (skill `adr-madr`)
e escala ao agente `arquiteto`.

---

## 0. Comandos

Não há wrapper Maven — usa `mvn` do sistema. Web usa **npm workspaces**
(`site` + `bff`) a partir de `web/`. CI canónico em `.github/workflows/ci.yml`.

**Ambiente local** (a partir da raiz — o `--env-file` apanha o `.env`):
```bash
cp .env.example .env
docker compose -f infra/docker-compose.yml --env-file .env up -d      # postgres, keycloak, minio
docker compose -f infra/docker-compose.yml --env-file .env --profile redis up -d   # + redis (ADR-0006)
docker compose -f infra/docker-compose.yml --env-file .env down -v     # reset total (apaga volumes)
```
Utilizadores fixture do realm (dev-only) e portas: ver `infra/README.md`.

**Backend** (`cd backend`):
```bash
mvn -B -ntp verify                    # build + todos os testes (o que a CI corre)
mvn test -Dtest=NomeDoTeste           # um teste
mvn test -Dtest=NomeDoTeste#metodo    # um método
mvn test -Dtest='*ModularityTests,*ApplicationModules*' -DfailIfNoTests=false   # fronteiras Spring Modulith
```
A verificação de fronteiras (`ApplicationModules.verify()`) é **obrigatória** e
falha a CI se não existir teste que a exerça.

**Web** (`cd web`):
```bash
npm ci
npm run dev:site        # SPA (Vite)
npm run dev:bff         # BFF (Express, tsx watch)
npm run lint            # eslint --max-warnings 0 (site + bff)
npm run typecheck
npm test                # vitest (site + bff); um ficheiro: npm test --workspace site -- src/x.test.ts
npm run test:e2e        # Playwright (web/e2e)
npm run build
npm run generate:api    # regenera tipos TS do openapi.yaml — nunca editar à mão
```

**Mobile** (`cd mobile`):
```bash
flutter pub get
flutter analyze --fatal-infos         # a CI usa --fatal-infos
flutter test                          # um ficheiro: flutter test test/x_test.dart
dart run build_runner build --delete-conflicting-outputs   # regenera cliente/código gerado
```

**Contrato**: `npx @redocly/cli lint docs/api/openapi.yaml` (a CI valida o OpenAPI).

---

## 1. Layout

```
service-match/
├── CLAUDE.md                 # este ficheiro
├── .claude/
│   ├── agents/               # definições dos agentes
│   └── skills/               # skills partilhadas (procedimentos reutilizáveis)
├── docs/
│   ├── ARQUITETURA.md        # especificação funcional + arquitetura
│   ├── AGENTES.md            # plano de execução paralela (ondas)
│   ├── adr/                  # decisões arquiteturais (MADR)
│   └── api/openapi.yaml      # contrato único, partilhado por web e mobile
├── backend/                  # Spring Boot + Spring Modulith (Java 21)
├── web/                      # React + Vite + TypeScript (+ BFF)
├── mobile/                   # Flutter (iOS + Android)
└── infra/                    # docker-compose, realm Keycloak, CI/CD, IaC
```

## 2. Regra de ouro: contrato primeiro

`docs/api/openapi.yaml` é o **único** ponto de acordo entre backend, web e mobile.

1. Qualquer mudança de API começa por uma alteração ao contrato, feita **apenas**
   pelo agente `api-contract`.
2. Backend, web e mobile **implementam** o contrato; nunca o inferem do código
   uns dos outros.
3. Código gerado (cliente Dart, tipos TypeScript, DTOs) **nunca é editado à mão**
   e nunca é a fonte de verdade — regenera-se.
4. A evolução é **aditiva**: não se remove nem se renomeia campo, não se aperta
   validação, não se muda o significado de um valor de enum já publicado. Ver
   `docs/adr/0008` e a skill `openapi-contract-first`.

Exceção: `docs/api/bff-native.yaml` (dono `api-contract`) é o contrato de
`/auth/native/**` entre a app e o BFF (ADR-0021). Evolui com as mesmas regras.

## 3. Matriz de ownership (escrita exclusiva)

Um caminho tem **um único agente com direito de escrita**. Os restantes podem ler.
É isto que torna a execução paralela segura.

| Caminho | Agente proprietário |
|---|---|
| `docs/ARQUITETURA.md`, `docs/adr/**` | `arquiteto` |
| `docs/api/**` | `api-contract` |
| `backend/pom.xml`, `backend/**/config/**`, `backend/**/platform/**`, `backend/src/main/resources/application*.yml`, `backend/**/modules/{uploads,notifications}/**`, `backend/**/modules/*/package-info.java` | `backend-platform` |
| `backend/**/modules/{users,providers,requests,proposals,bookings,reviews,categories,chat}/**` — exceto `package-info.java` | `backend-domain` |
| `backend/**/modules/{matching,geo,search}/**` — exceto `package-info.java` | `backend-matching` |
| `backend/**/modules/{billing,payments}/**` — exceto `package-info.java` | `backend-payments` |
| `backend/src/main/resources/db/migration/**` | `db-migrations` |
| `backend/src/main/resources/db/seed/**` (dados de demonstração dev-only, ADR-0013) | `db-migrations` |
| `backend/src/test/resources/{stripe,imaliway}/**` (*fixtures* dos adaptadores de pagamento) | `backend-payments` |
| `backend/src/test/**` (testes de integração transversais) — exceto `test/resources/{stripe,imaliway}/**` | `qa-e2e` |
| `web/**` | `web-frontend` |
| `mobile/**` | `mobile-flutter` |
| `infra/**`, `.github/workflows/**` | `platform-infra` |
| `.claude/**`, `CLAUDE.md`, `CONTEXT.md` (glossário), `usage.md` (guia operacional) | `arquiteto` |

**Ficheiros de build partilhados** (`backend/pom.xml`, `web/package.json`,
`mobile/pubspec.yaml`) são pontos de conflito garantidos. Regra: quem precisa de
uma dependência nova **pede-a** ao proprietário do ficheiro em vez de a
adicionar. Nunca dois agentes editam o mesmo POM na mesma onda.

**Todo o endpoint do contrato tem um módulo dono.** Regra de colocação: endpoint
com **estado persistido** → módulo em `modules/`; endpoint **derivado apenas de
configuração** → `platform/`. Daí `GET /v1/app/version-status` viver em
`platform/appversion` (regras por configuração, sem tabela) e não ser módulo.
Mapa das capacidades que não estavam atribuídas:

| Endpoint | Módulo | Agente |
|---|---|---|
| `GET /v1/categories` | `modules/categories` | `backend-domain` |
| `GET`/`POST /v1/conversations/{id}/messages` | `modules/chat` | `backend-domain` |
| `POST /v1/uploads` | `modules/uploads` | `backend-platform` |
| `POST`/`DELETE /v1/device-tokens` | `modules/notifications` | `backend-platform` |
| `GET /v1/regions` | `modules/geo` | `backend-matching` |
| `GET /v1/admin/subscription-plans`, `PUT /v1/admin/subscription-plans/{code}` | `modules/billing` (escrita) + controlador em `modules/payments/web` | `backend-payments` |
| `POST /v1/subscriptions/me/payments`, `PUT /v1/subscriptions/me/payer`, `POST`/`DELETE /v1/subscriptions/me/non-renewal` | `modules/payments` | `backend-payments` |
| `GET /v1/app/version-status` | `platform/appversion` | `backend-platform` |

**`package-info.java` é declaração de fronteira, não implementação.** O
`@ApplicationModule` (nome, `allowedDependencies`, interfaces nomeadas) é escrito
**apenas** pelo `backend-platform`, inclusive dentro de módulos de outros agentes.
Nenhum agente alarga as suas próprias dependências permitidas — precisas de uma
dependência de módulo nova, pedes, com motivo. É o que impede que
`ApplicationModules.verify()` passe a ser auto-certificação.

## 4. Invariantes de segurança (não negociáveis)

Derivam dos ADR 0002, 0009, 0011, 0012, 0013, 0018 e 0021. Qualquer PR que os viole é
rejeitado, sem exceção.

- O backend é **apenas OAuth2 Resource Server**. Não emite tokens, não faz hash
  de passwords, não gere refresh tokens. O IdP é o Keycloak. O ADR-0012 **não
  flexibiliza isto**: muda quem *recolhe* as credenciais no web (formulário da
  SPA → BFF → Keycloak, *server-to-server*), nunca quem as valida. Nenhuma
  dependência de administração de IdP entra no `backend/pom.xml`; nenhum endpoint
  `/v1/**` recebe uma password.
- **Nunca** guardar tokens em `localStorage`/`sessionStorage`, e **nenhuma
  resposta do BFF ao browser contém `access_token` ou `refresh_token`** — nem no
  corpo da resposta de login. Web: padrão BFF com cookie `HttpOnly`/`Secure`/
  `SameSite`. Mobile: Keychain/Keystore, por RFC 8252 ou por
  `/auth/native/**` (ADR-0021), as únicas rotas do BFF que devolvem tokens, e
  nunca a um browser.
- **Nunca** usar webview embebido para autenticação em mobile (RFC 8252). O
  mobile só usa credenciais *first-party* através de `/auth/native/**`
  (ADR-0021). É um cliente público: nenhum segredo vai na app, e
  `directAccessGrantsEnabled` fica `false` em
  `servimatch-mobile` e `servimatch-web`.
- **A isenção de CSRF limita-se a `/auth/native/**`** (ADR-0021), que não usa
  cookies e recusa browsers. `ADMIN` não obtém tokens por estas rotas.
- **A password do utilizador vive num único pedido** (ADR-0012 D3; na app, nos
  dois encadeados de registo e login, ADR-0021): recebida pelo BFF, enviada ao
  Keycloak, descartada. Nunca em log, métrica, sessão,
  cookie, corpo de erro, nem reencaminhada ao backend.
- **`POST /auth/register` nunca reencaminha o `role` tal como chega**: *allowlist*
  `{CUSTOMER, PROVIDER}` no servidor. `ADMIN` não é atribuível por registo.
- **Respostas de autenticação não permitem enumerar utilizadores**: mesmo código,
  mesmo corpo e mesmo tempo de resposta para email inexistente e para password
  errada — e para registo com email já existente. O aviso ao titular vai por
  email, nunca na resposta HTTP.
- **Rate limiting de `/auth/**` por IP real, no BFF, antes de contactar o
  Keycloak.** O Keycloak passa a ver apenas o IP do BFF. `X-Forwarded-For` só é
  honrado a partir de proxies explicitamente confiáveis — mesma regra do
  `servimatch.rate-limit.trusted-proxies` no backend (lista de CIDR, vazia por
  omissão); `app.set('trust proxy', true)` no Express é **proibido**.
- **O client secret e o *service account* do BFF são material crítico**: fora do
  repositório (só `.env.example`), rotação definida, nunca `realm-admin`. O
  secret do realm de desenvolvimento é dev-only e não se reutiliza em lado nenhum.
- O *gating* por subscrição é uma **regra de domínio no servidor**. Um cliente
  nunca é autoridade sobre o seu plano; a UI só espelha o que o servidor decide.
- **A elegibilidade resolve-se na leitura, nunca a partir de estado projetado**
  (ADR-0011). O facto "subscrição" só é respondido por `billing`
  (`SubscriptionLifecycle`); o facto "aprovação" só por `providers`. Não se copia
  o estado da subscrição para outra tabela, e a regra que concede visibilidade
  (`ACTIVE`/`PAST_DUE` + período válido, ou `PAST_DUE` dentro do período de graça
  — ADR-0018 D13) tem **um único literal** no código, publicado por `billing`, e
  compara o fim do período e o fim da graça **na leitura** (falha fechada). Quem
  duplica a regra reabre o defeito.
- Webhooks de pagamento: verificar assinatura (e o *timestamp*, quando o gateway
  o assina), ser idempotentes (`raw_event_id` único) e ter job de reconciliação.
  Nunca ativar subscrição a partir de um evento não verificado.
- Uploads: validar por *magic bytes*, nunca por extensão; servir por URL assinado
  com expiração.
- **Dados de demonstração nunca chegam a produção** (ADR-0013). Vivem em
  `db/seed/**`, **fora do artefacto de produção**, e o arranque **aborta** se as
  *locations* efetivas do Flyway incluírem `db/seed` sem `local`/`dev` ativo.
  Configuração sozinha não é barreira: `SPRING_FLYWAY_LOCATIONS` no ambiente
  sobrepõe-se a qualquer `application*.yml`. Nenhum teste pode ler `db/seed`.
- Segredos não entram no repositório. `.env.example` sim, `.env` não.
- PII em logs: proibida — incluindo o número pagador (`payerMsisdn`, ADR-0018 D5),
  que sai sempre mascarado na API. Correlacionar por `correlation_id`, não por email.

## 5. Convenções

- **Java 21 LTS**; Spring Boot 3.5.x + Spring Modulith 1.4.x. Baseline **fechada**
  pelo ADR-0003; a migração para Boot 4.x tem critérios definidos e exige ADR novo.
- **Erros HTTP**: RFC 9457 Problem Details, `type` sob `https://errors.servimatch.pt/`.
- **Dinheiro**: sempre `amountCents` (inteiro) + `currency` ISO-4217. Nunca `double`.
  Mercado monomoeda `MZN` (centavos de metical); nenhum `EUR` em código novo.
- **Locale e fuso** (ADR-0017 D10): formatação `pt-MZ` numa constante única por
  cliente; apresentação e *jobs* de período em `Africa/Maputo`; armazenamento em UTC.
- **Paginação**: cursor, envelope `{ items, page: { nextCursor } }`.
- **Escritas não idempotentes**: aceitar cabeçalho `Idempotency-Key`.
- **Idioma**: código, identificadores e mensagens de commit em inglês;
  documentação e ADR em português (pt-PT).
- **Commits**: Conventional Commits com âmbito do módulo —
  `feat(matching): add radius coverage predicate`.
- **Branches**: `feat/<agente>/<assunto>`, uma por agente e por onda.
- Nada é considerado feito sem teste automatizado a cobrir o caminho principal
  **e** pelo menos um caso de erro.
- **Fixtures não fabricam estado que a produção tem de produzir** (ADR-0011 D9).
  Um teste leva o sistema ao estado pelo caminho de produção (API pública do
  módulo dono). `INSERT` direto só é tolerável se existir, no mesmo conjunto de
  testes, um teste que exercite a **transição** que produz esse estado. Corolário
  aplicável em revisão: toda a coluna lida por um predicado de decisão tem de ter,
  em produção, pelo menos um escritor identificável — se não tem, é defeito, não é
  "por implementar". Foi assim que o *gating* por subscrição passou meses verde e
  desligado.

## 6. Protocolo de execução paralela

Detalhe completo em `docs/AGENTES.md`. Resumo:

- **Onda 0 (sequencial, bloqueante)**: `arquiteto` → `api-contract` →
  `backend-platform` + `db-migrations` + `platform-infra`. Produz contrato,
  esqueleto compilável, schema e ambiente local. Nada mais arranca antes.
- **Onda 1 (paralela)**: `backend-domain`, `backend-matching`, `backend-payments`,
  `web-frontend`, `mobile-flutter`.
- **Onda 2 (paralela, só leitura + testes)**: `qa-e2e`, `security-auditor`.

Regras de coordenação:

1. Um agente que precise de escrever fora do seu âmbito **para** e reporta. Não
   negoceia sozinho a fronteira.
2. Alterações de contrato durante uma onda são pedidos ao `api-contract`, que as
   aplica e anuncia; os consumidores regeneram o cliente.
3. Cada agente deixa o ramo verde: compila, lint limpo, testes a passar.
4. Isolamento recomendado: um *git worktree* por agente quando corram em
   simultâneo sobre a mesma máquina.

## Agent skills

### Issue tracker

Issues em GitHub Issues (`fxavier/servce-match`, via `gh`); PRs externos não entram na triagem. See `docs/agents/issue-tracker.md`.

### Triage labels

Vocabulário canónico: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Contexto único: `CONTEXT.md` e `docs/adr/` na raiz. See `docs/agents/domain.md`.
