# Architecture Decision Records (ADR) — ServiMatch

Registo de decisões arquiteturais no formato [MADR](https://adr.github.io/madr/). Cada ADR captura uma decisão significativa, o contexto, as opções ponderadas e as consequências. Os ADRs são imutáveis: uma decisão substituída não é apagada — cria-se um novo ADR com estado `Aceite` e marca-se o anterior como `Substituído por ADR-XXXX`.

| ADR | Título | Estado |
|---|---|---|
| [ADR-0001](0001-modular-monolith-spring-modulith.md) | Modular Monolith com Spring Modulith | Aceite |
| [ADR-0002](0002-identidade-keycloak-oauth2-oidc.md) | Identidade delegada a Keycloak (OAuth2/OIDC) | Aceite — parcialmente substituído por [ADR-0012](0012-autenticacao-first-party-sobre-keycloak.md) (só na recolha de credenciais no cliente web) |
| [ADR-0003](0003-versao-stack-backend.md) | Versão do stack backend (Spring Boot 3.5 vs 4.x) | Aceite |
| [ADR-0004](0004-geolocalizacao-matching-postgis.md) | Geolocalização e matching com PostGIS | Aceite — parcialmente substituído por [ADR-0017](0017-mercado-mocambique.md) (só o significado de `region_code`: distrito moçambicano) |
| [ADR-0005](0005-pesquisa-postgresql-fts.md) | Pesquisa com PostgreSQL Full-Text Search primeiro | Aceite |
| [ADR-0006](0006-redis-condicional.md) | Redis condicional (single vs multi-instância) | Aceite |
| [ADR-0007](0007-pagamentos-multi-gateway.md) | Estratégia de pagamentos multi-gateway | Substituído por [ADR-0018](0018-pagamentos-imaliway-e-renovacao-por-push.md) |
| [ADR-0008](0008-app-movel-flutter.md) | Aplicação móvel Flutter (multi-cliente, app única, fast-follow) | Aceite — exceção única à regra aditiva registada no [ADR-0017](0017-mercado-mocambique.md) (D1) |
| [ADR-0009](0009-autenticacao-clientes-nativos.md) | Autenticação de clientes nativos (RFC 8252 / AppAuth + PKCE) | Aceite — parcialmente substituído por [ADR-0012](0012-autenticacao-first-party-sobre-keycloak.md) (delimita o âmbito ao mobile; o mobile mantém-se inalterado); emendado por [ADR-0021](0021-registo-de-conta-nativo-na-app-movel.md) (registo e login pelo BFF; RFC 8252 como recurso) |
| [ADR-0010](0010-acesso-sql-entre-modulos.md) | Acesso a tabelas de outro módulo: leitura sob condições, escrita proibida | Aceite |
| [ADR-0011](0011-elegibilidade-do-prestador-resolvida-na-leitura.md) | Elegibilidade do prestador resolvida na leitura, sem projeção desnormalizada | Aceite — D4 emendado por [ADR-0018](0018-pagamentos-imaliway-e-renovacao-por-push.md) (D13: graça no literal de visibilidade) |
| [ADR-0012](0012-autenticacao-first-party-sobre-keycloak.md) | Autenticação por credenciais *first-party* sobre o Keycloak | Aceite — D1, D3, D7 e D10 emendados por [ADR-0021](0021-registo-de-conta-nativo-na-app-movel.md) (só `/auth/native/**`) |
| [ADR-0013](0013-seed-de-demonstracao-dev-only.md) | Dados de demonstração como *seed* dev-only, fora das migrações versionadas | Aceite (adenda 2026-12-20: D8 `out-of-order` do Flyway só em `local`/`dev`) |
| [ADR-0014](0014-versao-da-api-stripe-fixada-no-codigo.md) | Versão da API Stripe fixada no código, com leitura tolerante à forma do payload | Substituído por [ADR-0018](0018-pagamentos-imaliway-e-renovacao-por-push.md) |
| [ADR-0015](0015-autosservico-de-subscricao-e-nao-renovacao.md) | Autosserviço de subscrição delegado ao gateway, e não-renovação como facto, não como estado | Parcialmente substituído por [ADR-0018](0018-pagamentos-imaliway-e-renovacao-por-push.md) (D1–D3, D5; D4 mantém-se) |
| [ADR-0016](0016-testes-de-integracao-de-gateway-com-payloads-capturados.md) | Testes de gateway com payloads capturados, e verificação periódica contra o fornecedor real | Aceite (exceção temporária para o iMaliWay até haver capturas do sandbox — ADR-0018) |
| [ADR-0017](0017-mercado-mocambique.md) | Mercado Moçambique — moradas por distrito, MZN e `pt-MZ`, com uma quebra de contrato única | Aceite (adenda 2026-12-20: fonte dos distritos confirmada; D10 no mobile com dados `pt_PT`) |
| [ADR-0018](0018-pagamentos-imaliway-e-renovacao-por-push.md) | Pagamentos iMaliWay e renovação por push | Aceite (adenda 2026-12-20: D27–D31; adenda 2: `EXPIRED` removido, preço acordado obrigatório, redação de D3 corrigida, endurecimento A8: guarda de preço, limite de pushes, quarentena só com hash; adenda 3: D34 cancelamento da graça guardado por estado, D35 janela de cobrança de renovação) |
| [ADR-0019](0019-gestao-de-planos-pelo-administrador.md) | Gestão de planos de subscrição pelo administrador | Aceite (adenda 2026-12-20: D20, D32; D33 provisória) |
| [ADR-0020](0020-administracao-fora-da-app-movel.md) | Administração na app móvel — as consolas de administração ficam no web | Proposto (decisão pendente do dono do produto; recomendação: só web, com `ADMIN` retirado dos tokens do `servimatch-mobile`) |
| [ADR-0021](0021-registo-de-conta-nativo-na-app-movel.md) | Registo e login nativos na app móvel, através do BFF | Aceite (em aberto: recuperação de password; eliminação de conta, que bloqueia a publicação nas lojas) |

## Estados possíveis

- **Proposto** — em discussão, ainda não vinculativo.
- **Aceite** — decisão em vigor.
- **Substituído** — substituído por um ADR posterior (indicar qual).
- **Descontinuado** — já não aplicável.

## Decisões com gatilho de reavaliação

Estas continuam em vigor, mas têm condições escritas que obrigam a **um ADR novo
que as substitua** (nunca a uma edição do original):

- **ADR-0003** — baseline Spring Boot 3.5.x + Modulith 1.4.x + Java 21 LTS. Os
  critérios de migração para Boot 4.x estão no próprio ADR.
- **ADR-0008** — app única cliente/prestador, marcada como reversível; reavaliar
  se a UX do prestador divergir de forma significativa. A exceção à regra aditiva
  do ADR-0017 (D1) é única: deixa de ser defensável assim que houver um cliente
  publicado.
- **ADR-0018** — TTL do push (D17) e formato dos eventos são provisórios até haver
  capturas do sandbox iMaliWay; a ativação em produção exige substituir as
  *fixtures* documentadas por capturas (ADR-0016). A regra de `paidAt` da adenda
  (D28) assume que o gateway impõe `expiration_datetime`; se o sandbox o desmentir,
  ADR novo. A adenda 2 regista três gatilhos: "plano em vigor" publicado por
  `billing` (F1), cancelamento da graça acoplado por tempo à reconciliação (F3,
  **resolvido pela adenda 3, D34**) e superfície operacional para
  `requires_manual_review` antes da ativação em produção (F5). D34 depende dos
  estados vivos de `payment`, dos `processing_status` dos eventos e de
  `RETRY_WINDOW`: mudar qualquer um exige rever D34; um `GRACE_CANCEL_FORCED` em
  produção obriga a rever `CANCEL_HOLD_LIMIT`. Um segundo gateway exige ADR novo (D3).
- **ADR-0019 D33** — descida de plano mantém o excedente, **provisória**: questão
  de produto em aberto. Se o dono do produto decidir outra regra, ADR novo.
- **ADR-0012** — o *grant* usado não é especificado pelo OAuth 2.1 e é proibido
  pela RFC 9700 §2.4. Substituição obrigatória assim que houver MFA, verificação
  de email como *required action* do IdP, login social/federação, termos com
  aceitação registada no IdP, ou um cliente que não seja *first-party*. Os mesmos
  gatilhos aplicam-se ao **ADR-0021**, que usa o mesmo *grant*.
