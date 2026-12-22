# ADR-0021: Registo e login nativos na app móvel, através do BFF

- **Estado:** Aceite
- **Data:** 2026-12-22
- **Decisores:** dono do produto (registo e "Entrar" nativos, password escrita uma só vez, sem
  verificação de email por enquanto), `arquiteto` (forma e limites; recomendava outra
  opção)
- **Relacionado:** ADR-0002 (Keycloak), ADR-0008 (app Flutter), ADR-0009 (RFC 8252
  no mobile), ADR-0012 (credenciais *first-party* no web), ADR-0020 (`ADMIN` fora
  da app, proposto)
- **Substituição:** emenda o ADR-0012 (D1, D3, D7, D10) e o ADR-0009, no registo e no
  login da app. Ver *O que muda nos ADR anteriores*.

## Contexto e Problema

A app deixa de exigir login à entrada: o visitante explora e só entra ao publicar um
pedido. Quem não tem conta precisa de a criar nesse momento. O dono do produto decidiu
que isso acontece num formulário da app (nome, email, password e tipo de conta), que a
password se escreve **uma só vez** e que o utilizador não se apercebe do Keycloak. No
mesmo dia decidiu também que o "Entrar" de quem regressa é um formulário da app (D8).

O ADR-0012 fechava esta porta: `/auth/**` existe só para o web (D1), os tokens não saem
do BFF (D3) e o mobile fica integralmente na RFC 8252 (D10). Pela RFC 8252, depois do
registo o utilizador teria de voltar a escrever a password na página do Keycloak.

### Factos verificados (2026-12-22)

No código:

1. `POST /auth/register` já responde o mesmo `201`, sem sessão, para email novo ou
   existente, e já limita, valida a *role* e normaliza o tempo
   (`web/bff/src/routes/auth.ts`).
2. O CSRF é global e *double submit*, com valor não assinado (`csrf.ts`, `app.ts`). Um
   *script* inventa o cookie e o cabeçalho; o CSRF só impede que outro site use o
   browser da vítima.
3. O limite é de 20 pedidos/minuto por IP e 5 por email, em memória (`config.ts`).
4. A sessão web dura no máximo 12 horas, é uma por utilizador e vive no BFF
   (`session.ts`).
5. Não há verificação de email, nem aviso ao titular de um email já registado
   (`auth.ts:184`), nem operação de eliminação de conta no contrato.

No Keycloak local (26.7.0), com o client `servimatch-bff` e `grant_type=password`:

6. Um utilizador criado pela Admin REST API obtém um token `Offline` **sem `exp`**.
7. Reutilizar um *refresh token* já trocado dá `invalid_grant` **e invalida também o
   mais recente**. Revogar termina a sessão *offline*.
8. Os utilizadores *fixture* do realm **não** podem pedir `offline_access`: `400
   not_allowed`, com a password certa.
9. O token de `admin.test` sai com `ADMIN` e `azp=servimatch-bff`, igual ao do web.

## Opções Consideradas

1. **Registo e login nativos pelo BFF**, que devolve tokens à app.
2. **Registo nativo pelo BFF e login pela RFC 8252**, no browser do sistema.
3. **Abrir `/registar` da web.**
4. **Registo na página do Keycloak** dentro do fluxo RFC 8252 (`prompt=create`).
5. **Direct Access Grant direto da app**, em `servimatch-mobile`.
6. **Endpoint de registo no backend.**

| | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Formulário na app | sim | sim | não | não |
| Vezes que escreve a password | **1** | 2 | 2 | **1** |
| Password passa pelo código da app | sim | sim | não | não |
| Tokens saem do BFF | **sim** | não | não | não |
| Conforme com a RFC 9700 §2.4 | **não** | sim, no mobile | sim, no mobile | sim |

## Decisão

Adota-se a **opção 1**, a única que cumpre os dois requisitos do dono do produto.

### D1 — Quatro rotas no BFF, só para a app

| Rota | Sucesso | Notas |
|---|---|---|
| `POST /auth/native/register` | `201 { registered: true }` | Núcleo partilhado com `/auth/register`. Nunca devolve tokens. |
| `POST /auth/native/login` | `200 { accessToken, refreshToken, expiresIn }` | Mesmo `401` para email inexistente e password errada. |
| `POST /auth/native/refresh` | igual ao login | `401 session-expired` **só** para `invalid_grant`; `502` nas outras falhas. |
| `POST /auth/native/logout` | `204` | Revoga o *refresh token*. |

- Registo e login são **pedidos separados**: se o registo devolvesse tokens, revelaria
  se o email já existia. A app encadeia-os.
- Respostas com tokens levam `Cache-Control: no-store`. Nenhuma define cookies.
- **Ao browser continua a não chegar token nenhum**, sem exceção.
- Nenhum `/v1/**` recebe password; o backend não muda. `/api/**` continua só do web.
- Contrato em `docs/api/bff-native.yaml`, do `api-contract`, com evolução aditiva
  (ADR-0008). Não entra em `openapi.yaml`, que é o contrato do *resource server*.

### D2 — Client: `servimatch-bff`; `servimatch-mobile` não muda

- O *grant* é feito pelo BFF, com o client confidencial e `offline_access`. O login do
  web **não** passa a pedir `offline_access`.
- `servimatch-mobile` continua público e **sem** Direct Access Grant.
- O *refresh token* pertence a `servimatch-bff`: só o BFF o renova e revoga. A app
  guarda a origem da sessão (nativa ou RFC 8252) e usa o caminho correspondente.
- **`ADMIN` não entra por aqui.** Se o token obtido no login **ou na renovação**
  contiver `ADMIN`, o BFF revoga-o e responde `403 account-not-allowed`. Sem isto, um
  token de administração com `azp=servimatch-bff` ficaria no telefone sem prazo, e a
  *allowlist* de `azp` proposta no ADR-0020 (R3) não o distinguiria do web.
- **Recomendado antes de produção:** um client confidencial próprio, sem *service
  account*, com *scope* limitado a `CUSTOMER`/`PROVIDER` e duração máxima de sessão.
  Separa segredos, distingue `azp` e permite revogar só as sessões nativas.

### D3 — CSRF: isenção limitada a `/auth/native/**`

- As rotas não leem nem criam cookies, portanto não há credencial que o browser anexe
  sozinho nem *login-CSRF*. São montadas antes de `verifyCsrf`, que não muda.
- Recusam browsers: `403` com `Origin` ou `Sec-Fetch-Site`, `415` se não for JSON. O BFF
  continua sem CORS. Isto **não autentica a app**; um *script* omite os cabeçalhos.

### D4 — Abuso

- **Nenhum segredo embutido na app** (RFC 8252 §8.5).
- Registo e login usam as **mesmas instâncias** de limitador do web, por IP real e por
  email, antes do Keycloak. O registo tem ainda uma janela diária por IP.
- A renovação tem **limitador próprio**. No balde do login, telefones que partilham o IP
  da operadora bloqueariam as entradas uns dos outros.
- As rotas entram pelo *ingress* do web e o BFF não é alcançável por fora dele;
  `TRUST_PROXY_HOPS` é uma contagem de saltos e um caminho mais curto permitiria forjar
  o IP.
- `NATIVE_AUTH_ENABLED`, desligado por omissão, dá `503 native-auth-disabled` **em
  registo e login**; a app oferece então `/registar` da web e o login pelo browser (D8). **Renovação e logout
  continuam ativos**: desligá-los expulsaria todos os utilizadores em cinco minutos e
  impediria a revogação.
- App Attest e Play Integrity ficam para quando houver abuso medido que os limites não
  contenham.

### D5 — *Role*, enumeração e password

- *Allowlist* `{CUSTOMER, PROVIDER}` no servidor; tempo e respostas iguais aos do web.
- Se o login após o registo falhar, o texto é neutro ("Não foi possível entrar com estes
  dados"). Não afirma que a conta foi criada nem que já existia.
- A password vive no formulário e nos dois pedidos encadeados. Nunca é guardada,
  registada em log ou posta em estado global, e desaparece quando o formulário fecha. Se o
  envio falhar, fica no campo, para não obrigar a escrevê-la outra vez.
- Um valor que só o Keycloak recuse (`400`) responde `201`, como um email existente. Para
  um email existente o Keycloak dá `409` antes de validar o resto, e a diferença permitia
  enumerar contas. O registo consome a quota de login nos dois casos.
- Cliente HTTP isolado, sem os interceptores nem o *logger* da API. Em *release*, só
  `https`. Sem *webview*.

### D6 — Sessão na app

- *Refresh token* em Keychain/Keystore; *access token* só em memória (ADR-0009).
- Renovações em série: duas em paralelo matam a sessão (facto 7).
- Só `401 session-expired` e `403 account-not-allowed` apagam a sessão local. Falta de
  rede, `429`, `502` e `503` conservam-na.
- Entrar, registar, renovar e sair correm um de cada vez sobre a sessão guardada.

### D7 — Verificação de email

O registo abre **sem verificação de email, por enquanto**, aceite pelo dono do produto.
Nenhum predicado pode ler `email_verified` (ADR-0012 D5).

### D8 — "Entrar" para quem regressa

- É um formulário da app sobre `POST /auth/native/login`. As sessões que daí saem são
  nativas (D2, D6).
- **A RFC 8252 fica como recurso**: com `503 native-auth-disabled` a app oferece "Entrar
  pelo browser". As sessões já abertas por esse caminho continuam a renovar-se por ele.
- Contas `ADMIN` recebem uma mensagem própria e não entram por este formulário.
- **Não há recuperação de password** (ADR-0012), nem envio de email configurado. O ecrã
  encaminha para os contactos do site.

## Questões em aberto

- **Recuperação de password.** Não existe no site nem na app; quem a esquecer depende do
  suporte. Precisa de envio de email e de decisão própria.
- **Eliminação de conta: bloqueia a publicação nas lojas.** A Apple e a Google exigem-na
  a apps com criação de conta. Hoje não existe e precisa de ADR próprio.

## Racional

**A RFC 9700 §2.4 diz que este *grant* "MUST NOT be used".** O ADR-0012 tolerou-o para um
cliente *first-party* e confidencial, com a password a viver num pedido. O BFF continua a
ser esse cliente. O que esta decisão acrescenta é um segundo sítio onde a password existe
em claro (a app) e tokens entregues a um cliente que não prova quem é.

**A recomendação do `arquiteto` era outra:** lançar primeiro com `/registar` da web e, se
a dupla escrita fosse inaceitável, usar `prompt=create`, que cumpre a norma. O dono do
produto recusou ambas por exigir uma só escrita e formulário na app.

**O risco adicional é real, mas limitado.** `/auth/login` do web já dá a um *script* que
conheça a password uma sessão utilizável em `/api/**`. Trocar uma password por acesso não
é, portanto, uma capacidade nova, e o orçamento de tentativas é o mesmo. É novo:

- o token vai direto ao backend, sem passar pelo BFF;
- a sessão deixa de ter as 12 horas de máximo e o limite de uma por utilizador do web. A
  sessão *offline* não tem prazo absoluto e só expira após 30 dias sem uso;
- reiniciar o BFF ou desligar o interruptor não termina sessões; é preciso revogar.

A sessão longa no telefone já existia com a RFC 8252 (`offline_access`). A diferença é que
agora se obtém só com a password, sem passar pela página do IdP.

## O que muda nos ADR anteriores

| Decisão | Efeito |
|---|---|
| ADR-0012 D1 | **Emendado**: mais quatro rotas, isentas de *double submit* (D3), com contrato próprio. As do web não mudam. |
| ADR-0012 D3 | **Emendado** só em `/auth/native/**`: os tokens vão para a app. Para o browser mantém-se. |
| ADR-0012 D7 | **Estendido** às rotas novas. |
| ADR-0012 D10 | **Emendado**: o mobile usa o BFF no registo e no login; a RFC 8252 fica como recurso (D8). A proibição de Direct Access Grant em `servimatch-mobile` mantém-se. |
| ADR-0009 | **Emendado** no mesmo âmbito: a app vê a password e depende do BFF nessas sessões. O resto mantém-se. |

Os gatilhos de substituição do ADR-0012 (MFA, login social, *required actions*) aplicam-se
também a este ADR.

## Consequências

**Positivas**

- Conta criada e sessão iniciada sem sair da app, com uma só escrita da password.
- Regras de registo e login num só sítio, partilhadas com o web.
- Backend, realm e CSRF do web não mudam.

**Negativas / Custos**

- **Usa um *grant* proibido pela RFC 9700** em mais um cliente; voltar atrás fica mais caro
  com cada versão publicada.
- **Tokens fora do BFF**, de longa duração, num dispositivo que não controlamos.
- **O BFF passa a ser crítico para a app**: se cair, estas sessões não se renovam.
- **Uma resposta de renovação perdida na rede termina a sessão** (facto 7), e o utilizador
  tem de entrar de novo.
- MFA e login social ficam fechados também neste caminho.
- O Keycloak vê o IP do BFF nestes logins; a investigação depende dos logs do BFF.
- **O segredo do BFF vale mais**: cria contas, autentica e renova sessões móveis.
  Rodá-lo sem coordenação interrompe as renovações.
- Habitua-se o utilizador a escrever a password fora da página do IdP.
- Mais contas com emails não verificados, incluindo de terceiros.
- Dois tipos de sessão na app, com renovação e logout diferentes.

## Trabalho por agente

| Agente | Trabalho |
|---|---|
| `api-contract` | `docs/api/bff-native.yaml` |
| `web-frontend` | Rotas, limites, interruptor, recusa de `ADMIN`, testes, `web/bff/README.md` |
| `mobile-flutter` | Formulário, cliente HTTP isolado, origem da sessão, renovação em série |
| `platform-infra` | *Ingress*, saltos de proxy, *lint* do contrato na CI, `offline_access` nos utilizadores *fixture*, client dedicado (recomendado) |
| `qa-e2e`, `security-auditor` | Fluxo completo e revisão, antes de ligar o interruptor em produção |

### Testes exigidos

- **Registo:** email novo e existente indistinguíveis em estado, corpo, cabeçalhos e tempo;
  `ADMIN` recusado sem contactar o Keycloak.
- **Login:** email inexistente e password errada indistinguíveis; `no-store`; sem
  `Set-Cookie`; conta `ADMIN` recusada e token revogado, no login e na renovação.
- **Renovação:** `invalid_grant` dá `401`; falha de rede ou `5xx` do Keycloak dá `502`.
- **Regressão do web:** `/auth/register`, `/auth/login`, `/auth/logout` e `/api/**` dão
  `403` sem CSRF; nenhuma resposta do login web contém tokens; variantes do caminho não
  alargam a isenção.
- **Abuso:** alternar entre rotas web e nativas não duplica a quota; `X-Forwarded-For`
  forjado não a contorna; `Origin` dá `403`; não-JSON dá `415`.
- **Interruptor desligado:** registo e login dão `503`; renovação e logout funcionam.
- **Mobile:** falta de rede não apaga a sessão; uma só renovação em simultâneo; cada sessão
  usa o caminho da sua origem; password e tokens nunca em log; *release* recusa `http`.
- **Keycloak real:** registo, login, chamada a `/v1/**`, renovação e revogação.

## Alternativas rejeitadas

- **Opção 2:** a password escreve-se duas vezes. Recusada pelo dono do produto.
- **Opção 3:** mesma razão, e a Apple considera inadequado enviar o registo para o browser
  por omissão.
- **Opção 4:** tecnicamente a melhor com uma só escrita, mas o formulário é do Keycloak e
  reabre o auto-registo fechado pelo ADR-0012 D6.
- **Opção 5:** cliente público, sem os limites do BFF (ADR-0012 D10).
- **Opção 6:** viola "nenhum `/v1/**` recebe password".
- **O registo devolver tokens:** revelaria se o email já existia.
- **Usar as rotas do web, imitando o cookie CSRF:** prenderia apps publicadas a um detalhe
  interno do web.
- **Segredo embutido ou cabeçalho "sou a app":** extraível ou imitável.

## Lacunas

- Os factos 6 a 9 foram testados só no Keycloak local; falta testar num dispositivo e num
  ambiente com proxy.
- Não há dados sobre a partilha de IP nas operadoras moçambicanas; os limites são por afinar.

## Ligações

Consultadas em 2026-12-22.

- RFC 9700, §2.4: https://www.rfc-editor.org/rfc/rfc9700
- RFC 8252, §8.5 e §8.12: https://www.rfc-editor.org/rfc/rfc8252
- Keycloak 26.1.0, `prompt=create`: https://www.keycloak.org/2025/01/keycloak-2610-released
- Apple, eliminação de conta e registo no browser:
  https://developer.apple.com/support/offering-account-deletion-in-your-app
- Google Play, eliminação de conta:
  https://support.google.com/googleplay/android-developer/answer/13327111
- Play Integrity: https://developer.android.com/google/play/integrity/overview
