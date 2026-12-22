# ADR-0020: Administração na app móvel — as consolas de administração ficam no web

- **Estado:** Proposto
- **Data:** 2026-12-22
- **Decisores:** humano (dono do produto) — **decisão pendente**; proposta do `arquiteto`
- **Relacionado:** ADR-0002 (Keycloak, *roles*), ADR-0008 (app única Cliente/Prestador),
  ADR-0009 (RFC 8252 no mobile), ADR-0011 D7 (superfície `/v1/admin/**`),
  ADR-0012 (credenciais *first-party* no web), ADR-0018 D16 (revisão manual de
  pagamentos), ADR-0019 (gestão de planos)

> **Este ADR não é vinculativo.** Regista opções, riscos e uma **recomendação**
> do `arquiteto`. A decisão pertence ao dono do produto; até ela ser tomada e o
> estado passar a `Aceite`, nenhum agente implementa nenhuma das opções.

## Contexto e Problema

O ADR-0008 decidiu uma **app única que se adapta ao *role* (Cliente ou Prestador)
após login**. O `ADMIN` não está no âmbito da app: não foi opção considerada nem
excluída — simplesmente não foi falado.

Entretanto o web ganhou três consolas de administração, todas sobre `/v1/admin/**`
(restrito a `ROLE_ADMIN` ao nível do URL, `backend/.../config/SecurityConfig.java:196`):

| Consola web (`web/site/src/features/admin/`) | Operações do contrato | Natureza |
|---|---|---|
| `AdminApprovalConsole.tsx` | `decideProviderApproval` (`PATCH /v1/admin/providers/{providerId}/approval`) | escrita: aprova, rejeita, suspende prestadores |
| `AdminPlansConsole.tsx` | `listAllSubscriptionPlans`, `updateSubscriptionPlan` (`PUT /v1/admin/subscription-plans/{code}`) | escrita: preço, limites, *boost*, selo, ativo (ADR-0019 D9) |
| `AdminPaymentReviewsConsole.tsx` | `listAdminPayments`, `resolvePaymentReview` | leitura de pagamentos (número pagador mascarado) + resolução única e irreversível (ADR-0018 D16) |

O pedido do run `mobile-parity` é levar estas três consolas para a app Flutter.
Não é uma funcionalidade a mais: é pôr um **token com `ADMIN`** num cliente público
instalado em telemóveis, o que mexe no modelo de ameaça fixado pelos ADR-0009 e
ADR-0012.

### Factos verificados no repositório (2026-12-22)

1. **O `ADMIN` já chega hoje aos tokens do `servimatch-mobile`.** O client
   (`infra/keycloak/realm-servimatch.json:135-167`) não declara `fullScopeAllowed`
   nem `defaultClientScopes`, logo herda os valores por omissão do Keycloak: *full
   scope* ativo e o *client scope* `roles` por omissão — o token leva **todas** as
   *roles* de realm do utilizador em `realm_access.roles`. Um administrador que
   inicie sessão na app recebe hoje um token com `ADMIN`. A app reconhece o valor
   (`mobile/lib/core/auth/models/user_role.dart:16`) mas não o usa para navegação.
2. **A app pede `offline_access`** (`mobile/lib/core/config/app_environment.dart:71`).
   No realm, a sessão *offline* tem *idle* de 30 dias
   (`offlineSessionIdleTimeout: 2592000`, linha 38) e **sem tempo de vida máximo**
   (`offlineSessionMaxLifespanEnabled: false`, linha 39). A rotação está ativa
   (`revokeRefreshToken: true`, `refreshTokenMaxReuse: 0`, linhas 45-46); o *access
   token* vive 300 s (linha 32).
3. **O backend não distingue o client de origem.** Valida a audiência
   `servimatch-backend` (`backend/src/main/resources/application.yml:86`) e extrai
   as *roles* de `realm_access.roles` (`KeycloakRoleConverter`). Não lê `azp` nem
   `acr`. Um token `ADMIN` emitido para `servimatch-mobile` é, para o backend,
   indistinguível de um emitido para `servimatch-bff`.
4. **O realm não tem segundo fator nem fluxos personalizados.** Não há
   `authenticationFlows`, OTP/WebAuthn, nem mapeamento ACR→LoA no export. *Step-up*
   não é configuração a ligar: é trabalho de realm por fazer.
5. **A auditoria de ações de administração não regista o client.** Aprovação
   (`ProvidersService`) e planos (`DefaultSubscriptionPlanAdministration`) escrevem
   `AuditLog` com ator e `correlation_id`; a resolução de revisão de pagamento
   regista `reviewed_by` (`sub`) e `reviewed_at` nas colunas do `payment` (V27), sem
   entrada em `AuditLog`. Em nenhum dos casos fica registado `azp`, `acr` ou
   dispositivo.
6. **No web, o token `ADMIN` nunca sai do servidor.** O BFF guarda os tokens na
   sessão do lado do servidor e o browser só tem um cookie `HttpOnly` (ADR-0012,
   CLAUDE.md §4). O login do administrador no web é o mesmo *grant* de credenciais
   do ADR-0012, também sem segundo fator.

Material sensível no export citado só por localização: `realm-servimatch.json:108`
(*client secret* dev-only do `servimatch-bff`) e linhas 220, 233, 246, 259
(passwords dos utilizadores *fixture* dev-only). Nenhum valor é reproduzido aqui.

## Fatores de Decisão

- **Raio de dano de um dispositivo perdido ou comprometido.** Um telemóvel é
  perdido, roubado, partilhado e desbloqueado em público com muito mais frequência
  do que um posto de trabalho; um *refresh token* em Keychain/Keystore protege
  contra outra app, não contra quem tem o telefone desbloqueado.
- **Poder das operações.** Suspender um prestador retira-lhe visibilidade
  (ADR-0011); mudar preço aplica-se a todos os *checkouts* seguintes sem aprovação
  a dois (ADR-0019, Consequências); resolver uma revisão de pagamento é único e não
  editável (ADR-0018 D16). Nenhuma destas tem desfazer automático.
- **Necessidade real.** Nenhuma das três operações tem urgência de minutos: a fila
  de revisão manual e a aprovação de prestadores toleram horas; a alteração de
  preço é rara.
- **Custo de manter duas implementações** de cada consola (web e Flutter) sobre o
  mesmo contrato, com testes de autorização e de UX em ambas.
- **Invariantes do CLAUDE.md §4**, em particular a RFC 8252 no mobile (sem
  *webview*, cliente público, sem *secret*) — não se flexibilizam.
- **Coerência com ADR-0008**: app única, *role* adapta a UX, a diferença entre
  perfis é de UX e *gating*, não de produto.

## Opções Consideradas

1. **Administração só no web** (estado atual de facto), fechando o *gap* do facto 1:
   o `servimatch-mobile` deixa de poder receber `ADMIN`.
2. **Administração na app, só leitura**: listar planos e pagamentos em revisão,
   ver estado de aprovação; as escritas continuam no web.
3. **Administração na app, completa**: as três consolas com as cinco operações.

Para as opções 2 e 3 há uma sub-decisão de realm:

- **(a)** o mesmo client `servimatch-mobile` passa a carregar `ADMIN`;
- **(b)** client dedicado `servimatch-mobile-admin` na mesma app, com política
  própria de sessão e *step-up*;
- **(c)** app de administração separada (binário e client próprios).

## Análise por opção

### Opção 1 — Só web

**Riscos.** Nenhum risco novo. Fecha um que existe hoje (facto 1): sem esta
correção, a recusa de administração na app é apenas de UX — um administrador que
use a app tem um *offline token* `ADMIN` com 30 dias de *idle* e sem limite
absoluto no telefone, e qualquer chamada direta a `/v1/admin/**` com esse token é
aceite.

**Impacto no realm.** No `servimatch-mobile`: `fullScopeAllowed: false` e
*scope mapping* explícito só para `CUSTOMER` e `PROVIDER`. O token de um
administrador que entre na app deixa de levar `ADMIN`; a app trata-o como
utilizador sem perfil de cliente/prestador (ecrã de "conta sem acesso na app").
Opcionalmente, defesa em profundidade no backend: `/v1/admin/**` recusa tokens cujo
`azp` não seja um client autorizado para administração (hoje `servimatch-bff`) —
mudança no `SecurityConfig`, pedido ao `backend-platform`.

### Opção 2 — Só leitura na app

**Riscos.** "Só leitura" é uma propriedade da **UI, não do token**. Com 2(a), o
token na app é exatamente o mesmo que permite as escritas; quem o extrair (ou quem
tiver o telefone desbloqueado e um cliente HTTP) aprova, suspende e muda preços.
Para a leitura ser uma fronteira de segurança seria preciso uma autoridade nova no
backend (p. ex. `ADMIN_READ`, ou um *scope* verificado pelo resource server) e a
separação das rotas `GET` e de escrita em `/v1/admin/**` — mudança de modelo de
*roles* do ADR-0002, com ADR próprio. Expõe também dados de pagamento (montantes,
estado, número pagador mascarado) num ecrã de telemóvel.

**Impacto no realm.** Só faz sentido com (b): client `servimatch-mobile-admin` com
`fullScopeAllowed: false`, *scope mapping* só para a autoridade de leitura nova,
sem `offline_access`, sessão curta. Com (a) não há ganho de segurança sobre a
opção 3.

### Opção 3 — Completa na app

**Riscos.**

- **Token `ADMIN` em dispositivo.** Cliente público (RFC 8252 §8.5): não há *secret*
  que prove que o pedido vem da app; o *refresh token* em Keychain/Keystore resiste
  a outras apps, não a um telefone desbloqueado, *rooted* ou a uma cópia de
  segurança mal configurada. Com o realm atual, a sessão *offline* não expira
  enquanto for usada (facto 2).
- **Perda/roubo.** O ADR-0009 prevê revogação no logout, mas não revogação remota
  por perda. Seria preciso procedimento operacional (revogar sessões do utilizador
  no Keycloak) e tempo de sessão suficientemente curto para que o atraso de
  reação não importe.
- **Step-up.** Sem segundo fator no realm (facto 4), não existe *step-up* possível
  hoje. Fazê-lo bem exige: segundo fator (OTP/WebAuthn) para utilizadores `ADMIN`;
  mapeamento ACR→LoA no realm e fluxo com a condição de *Level of Authentication*
  e `max_age`; o backend a **exigir** `acr` (e `auth_time` recente) nas escritas
  de `/v1/admin/**`, respondendo com o desafio da RFC 9470 quando insuficiente; e a
  app a reabrir o *system browser* com `acr_values`/`max_age` para reautenticar
  antes de cada escrita sensível. Biometria local (ADR-0009, reforço recomendado)
  **não** é *step-up*: o servidor não a vê.
- **Auditoria.** Hoje não se distingue uma ação feita no telemóvel de uma feita no
  web (facto 5), e a resolução de pagamentos nem passa pelo `AuditLog`. Com
  administração móvel, `azp` e `acr` teriam de entrar no registo de cada escrita,
  e a revisão de pagamentos passaria a escrever `AuditLog`.
- **Superfície de ataque.** As cinco operações `ROLE_ADMIN` passam a ter um
  cliente instalado em dispositivos fora de controlo da operação, com ciclo de
  atualização dependente das lojas (ADR-0008: clientes não atualizam à força). Uma
  falha na app de administração não se corrige com um *deploy*.
- **Interação com o ADR-0012.** Introduzir MFA no realm é um dos gatilhos de
  substituição do ADR-0012 (o *grant* de credenciais do web não suporta segundo
  fator). Mesmo que a MFA se limite ao fluxo de browser e aos administradores, o
  administrador no web continua a entrar sem ela — e passaria a haver um caminho
  mais forte (mobile) e um mais fraco (web) para os mesmos poderes. Na prática, a
  opção 3 feita com *step-up* arrasta a revisão do ADR-0012.

**Impacto no realm.**

- **3(a) — mesmo client.** Basta o *full scope* que já existe (facto 1); é a
  configuração mais fácil e a pior: os clientes e prestadores partilham política
  de sessão com administradores (30 dias *offline*), e não há forma de impor
  *step-up* ou sessão curta só a quem é `ADMIN` ao nível do client. **Não
  recomendável em nenhum cenário.**
- **3(b) — client dedicado na mesma app.** `servimatch-mobile-admin`, público, PKCE
  S256, *redirect* por App/Universal Link próprio, `fullScopeAllowed: false` com
  *scope mapping* só para `ADMIN`, **sem `offline_access`**, *client session idle*/
  *max* curtos (ordem de minutos/horas), ACR mínimo exigido; o
  `servimatch-mobile` fica com `fullScopeAllowed: false` e só `CUSTOMER`/`PROVIDER`
  (como na opção 1). A app gere duas sessões OIDC (uma por client) e só abre a de
  administração a pedido. O backend restringe `/v1/admin/**` a `azp ∈
  {servimatch-bff, servimatch-mobile-admin}` e exige `acr` nas escritas.
- **3(c) — app separada.** Isolamento máximo (binário e client próprios,
  distribuição restrita, p. ex. MDM/teste interno), à custa de um segundo
  *pipeline* de publicação — exatamente o que o ADR-0008 rejeitou ("duas apps
  separadas").

## Decisão

**Por decidir pelo dono do produto.**

### Recomendação do `arquiteto` (não vinculativa)

**Opção 1 — administração só no web**, com o *gap* do facto 1 fechado:

- **R1.** `servimatch-mobile` com `fullScopeAllowed: false` e *scope mapping* só
  para `CUSTOMER` e `PROVIDER` (trabalho do `platform-infra`, no export do realm e
  nos ambientes reais).
- **R2.** A app trata uma sessão sem `CUSTOMER` nem `PROVIDER` como "conta sem
  acesso na app", com indicação para usar o web (trabalho do `mobile-flutter`).
- **R3.** Defesa em profundidade no backend: `/v1/admin/**` só aceita tokens com
  `azp` numa *allowlist* configurável (hoje `servimatch-bff`), com teste de
  autorização que prove a recusa de um token `ADMIN` com `azp=servimatch-mobile`
  (trabalho do `backend-platform`; testes transversais do `qa-e2e`).
- **R4.** O ADR-0008 mantém-se sem alteração: este ADR apenas torna explícito que
  "Cliente ou Prestador" exclui `ADMIN`.

**Se o dono do produto quiser administração no telemóvel**, a recomendação
alternativa é **3(b) com *step-up* obrigatório nas escritas**, e só depois de
existirem, por esta ordem: segundo fator para `ADMIN` no realm; revisão do ADR-0012
para o administrador no web (para não haver caminho mais fraco); `acr`/`azp` no
`AuditLog` e auditoria da resolução de pagamentos; exigência de `acr` no backend
com desafio RFC 9470. A opção 2 só se justifica com uma autoridade de leitura
própria no backend; sem ela é a opção 3 com menos funcionalidade e o mesmo risco.
A 3(a) não deve ser aceite.

## Racional

As três operações não têm urgência que justifique o risco: a fila de revisão e a
aprovação toleram horas, e a alteração de preço é rara e cara de errar. A opção 1
custa pouco (duas alterações de configuração e um filtro de `azp`) e **reduz** o
risco atual, porque hoje o `ADMIN` já chega à app sem que ninguém o tenha
decidido. A opção 3 só é segura com trabalho de identidade que o projeto ainda não
tem (segundo fator, ACR, *step-up* no resource server, auditoria por client), e
esse trabalho deve ser feito primeiro para o web, onde o administrador já opera
hoje sem segundo fator. Levar a administração para o telemóvel antes disso seria
pôr o caminho mais exposto à frente do mais controlado.

## Consequências

### Se a recomendação (opção 1) for aceite

**Positivas**

- Nenhum token `ADMIN` em dispositivos móveis, nem por acidente.
- Uma única implementação de cada consola; o contrato `/v1/admin/**` não muda.
- O backend deixa de aceitar `ADMIN` vindo de clients não previstos (R3).

**Negativas / Custos**

- **Administradores sem ação em mobilidade.** Um pagamento em revisão ou um
  prestador a suspender com urgência espera por um computador. Aceite porque
  nenhuma das operações tem SLA de minutos — se passar a ter, este ADR é revisto.
- **Um utilizador que seja `ADMIN` e também `CUSTOMER`/`PROVIDER`** só vê na app o
  perfil não administrativo; tem de saber que a administração vive no web.
- **R3 acopla o backend ao `clientId`** dos clients do realm: renomear ou
  acrescentar um client de administração exige alterar a *allowlist*. Esquecer
  isso falha fechado (`403`), não aberto.
- **R1 tem de ser aplicado nos realms reais**, não só no export de
  desenvolvimento; o export não é o realm de produção.
- O administrador no web continua sem segundo fator; este ADR não o resolve
  (pertence à revisão do ADR-0012).

### Se for aceite a opção 2 ou 3

- O ADR-0008 fica **parcialmente substituído** por este ADR na parte "app única que
  se adapta ao *role* (Cliente ou Prestador)": a app passa a servir três perfis.
  O README regista `ADR-0008 — parcialmente substituído por ADR-0020 (âmbito de
  roles)`. Com 3(c) a substituição é mais funda: reabre a alternativa "duas apps"
  que o ADR-0008 rejeitou.
- O ADR-0009 fica **emendado** para o perfil administrativo: sem `offline_access`,
  sessão curta, *step-up* por ACR, e os reforços hoje "recomendados" (biometria,
  *pinning*, deteção de *root/jailbreak*) passam a obrigatórios na sessão de
  administração.
- O ADR-0012 tem de ser revisto antes (gatilho "MFA").
- O ADR-0002 é tocado se a opção 2 criar uma autoridade de leitura.
- Custos: segundo fator para administradores; fluxos e mapeamento ACR no realm;
  alterações ao `SecurityConfig` e ao `AuditLog`; duas sessões OIDC na app (3b);
  duplicação das três consolas e dos seus testes em Flutter; dependência das lojas
  para corrigir falhas da superfície de administração.

## Alternativas rejeitadas (na recomendação)

- **3(a) — `ADMIN` no `servimatch-mobile`:** partilha a política de sessão de
  30 dias *offline* dos clientes e prestadores e não permite impor *step-up* ou
  sessão curta só aos administradores.
- **Opção 2 sem autoridade de leitura no backend:** "só leitura" seria cosmético;
  o token permitiria todas as escritas.
- **Manter o estado atual sem R1-R3:** a administração "não está na app" só ao
  nível da UI; o token já tem o poder.
- **Biometria local como *step-up*:** invisível para o servidor; protege contra
  quem pega no telefone desbloqueado, não contra quem extrai o token.

## Lacunas desta proposta

- O *default* do Keycloak para `fullScopeAllowed` e para os *default client
  scopes* (facto 1) foi verificado na documentação, **não** num realm a correr;
  antes de aceitar, confirmar com um token real emitido para `servimatch-mobile` a
  um utilizador `ADMIN`.
- O *setting* de ACR mínimo por client do Keycloak 26.x (versão em
  `infra/docker-compose.yml:45`) não foi confirmado em fonte primária; o desenho de
  3(b) pressupõe que o *step-up* é imposto pelo backend (RFC 9470), não só pelo IdP.
- Não se sabe se os realms de *staging*/produção divergem do export.

## Ligações

Lidas em 2026-12-22.

- RFC 8252 — OAuth 2.0 for Native Apps (cliente público, §8.5):
  https://www.rfc-editor.org/rfc/rfc8252
- RFC 9470 — OAuth 2.0 Step Up Authentication Challenge Protocol (`acr_values`,
  `max_age`, desafio `insufficient_user_authentication`):
  https://www.rfc-editor.org/rfc/rfc9470
- RFC 9700 — Best Current Practice for OAuth 2.0 Security (*refresh tokens* em
  clientes públicos): https://www.rfc-editor.org/rfc/rfc9700
- Keycloak — Server Administration Guide (ACR→LoA, *step-up*, sessões *offline*):
  https://www.keycloak.org/docs/latest/server_admin/index.html
- Red Hat build of Keycloak 26.2 — *Assigning permissions using roles and groups*
  (por omissão cada client recebe todas as *roles* do utilizador; *Full Scope
  Allowed* e *role scope mappings*):
  https://docs.redhat.com/en/documentation/red_hat_build_of_keycloak/26.2/html/server_administration_guide/assigning_permissions_using_roles_and_groups
