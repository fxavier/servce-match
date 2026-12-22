# ServiMatch — Especificação Funcional e Arquitetura

| | |
|---|---|
| **Documento** | Especificação Funcional e Arquitetura de Referência |
| **Produto** | ServiMatch — Marketplace de serviços locais |
| **Versão** | 1.2 (mercado Moçambique — ADR-0017/0018/0019) |
| **Estado** | Baseline para MVP |
| **Data** | 2026-07-24 |
| **Âmbito** | Clientes: Web (React) e Mobile (Flutter, iOS + Android) · Backend (Spring Boot, Modular Monolith) · Keycloak |
| **Mercado** | Moçambique (único). Substituiu Portugal em 2026-12-19 — ver ADR-0017 |

> **Nota de leitura.** Este documento reescreve e consolida a especificação original, resolvendo inconsistências (nomeadamente a autenticação, que passa a ser exclusivamente **Keycloak + OAuth2/OIDC**), acrescentando requisitos não-funcionais, decisões arquiteturais justificadas (ADRs), modelo de dados detalhado, máquinas de estado, contratos de API essenciais e estratégia de matching geográfico. As recomendações estão marcadas com **Recomendação** e as decisões formais em **ADR-xx**. A **v1.1** promove a aplicação móvel **Flutter** de "evolução futura" a **cliente de primeira classe** — app única para **Cliente + Prestador**, **iOS + Android**, sequenciada como *fast-follow* do web (ver ADR-0008 e ADR-0009). A **v1.2** muda o mercado de Portugal para **Moçambique**: moradas por distrito, `MZN`, formatação `pt-MZ`, fuso `Africa/Maputo` (ADR-0017), pagamento por carteira móvel via iMaliWay com renovação por push (ADR-0018) e planos geridos pelo administrador (ADR-0019).

---

## 1. Sumário Executivo

O ServiMatch é um **marketplace B2C**, em **Moçambique**, que liga clientes a profissionais/empresas de serviços locais (limpeza, canalização, eletricidade, pintura, carpintaria, jardinagem, construção, remodelações, climatização, mudanças, reparações, assistência técnica, manutenção, entre outros).

O modelo de receita é **subscrição do lado da oferta**: o cliente usa a plataforma gratuitamente e paga zero por publicar pedidos; o prestador precisa de uma **subscrição ativa** para ser visível, receber pedidos e enviar propostas. Isto define um *marketplace com monetização single-sided* — decisão que simplifica a operação no MVP (sem gestão de escrow nem fluxo de dinheiro entre partes), a troco de um risco de arranque (*chicken-and-egg*) que a estratégia de go-to-market tem de endereçar.

Arquiteturalmente, adota-se um **Modular Monolith com Spring Modulith**, com fronteiras de módulo explícitas e comunicação inter-módulo por **eventos de domínio**, mantendo a opção de extrair módulos para serviços independentes se e quando o volume o justificar. A autenticação e a gestão de identidade são delegadas ao **Keycloak** (OAuth2/OIDC), ficando o backend como *OAuth2 Resource Server* sem lógica de credenciais própria.

O sistema é **multi-cliente**: uma aplicação **web (React)** e uma aplicação **móvel (Flutter, iOS + Android)** consomem a mesma API REST. Isto torna a **estabilidade e o versionamento do contrato de API** um requisito central (§11.4), porque os clientes móveis não se atualizam de forma instantânea. A app móvel é uma **app única adaptável por *role*** (Cliente ou Prestador após login) e arranca como *fast-follow* do web, reutilizando o backend já validado.

---

## 2. Visão Geral e Contexto

### 2.1 Problema

A contratação de serviços locais é fragmentada e de baixa confiança: o cliente não sabe quem está disponível na sua zona, não consegue comparar orçamentos com facilidade e não tem sinais de reputação fiáveis. O prestador, por seu lado, não tem um canal previsível de aquisição de leads qualificados.

### 2.2 Proposta de valor

- **Cliente:** publica um pedido uma vez e recebe propostas de prestadores **qualificados, ativos e da sua zona**, com chat e avaliações para reduzir incerteza. Custo zero.
- **Prestador:** acesso a *leads* segmentados por categoria e localização mediante subscrição mensal previsível.

### 2.3 Princípios de arquitetura

1. **Simplicidade primeiro.** Modular monolith antes de microserviços; extrair só perante pressão real de escala/organização (ver ADR-01).
2. **Fronteiras explícitas.** Cada módulo expõe uma API mínima e comunica por eventos; nada de acesso direto a tabelas de outro módulo.
3. **Identidade delegada.** Zero gestão de passwords/tokens no código de aplicação (ver ADR-02).
4. **Estado como cidadão de primeira classe.** Entidades centrais (pedido, proposta, subscrição) modeladas como máquinas de estado explícitas.
5. **Observabilidade desde o dia 1.** Logs estruturados, métricas e tracing distribuído por defeito.
6. **API-first / multi-cliente.** A API REST é o contrato partilhado por web e mobile: *client-agnostic*, versionada e com **compatibilidade retroativa** (um cliente móvel numa versão antiga tem de continuar a funcionar). O contrato é descrito em **OpenAPI** e verificado por testes de contrato.

---

## 3. Modelo de Negócio

### 3.1 Tipo de marketplace

**B2C, monetização single-sided (lado da oferta).** O fluxo de pagamento no MVP é exclusivamente **prestador → plataforma** (subscrição). Não há fluxo de dinheiro cliente → prestador dentro da plataforma no MVP; o pagamento do serviço é acordado e liquidado fora da plataforma. Escrow/pagamentos entre partes ficam para evolução futura (ver §20).

### 3.2 Cliente

Utiliza a plataforma **gratuitamente**. Pode: criar conta, publicar pedidos, receber propostas, conversar com prestadores, escolher o orçamento, avaliar serviços. Não há qualquer custo associado à publicação de pedidos.

### 3.3 Prestador

Requer **subscrição ativa** para operar. A tabela abaixo formaliza o que é permitido em cada estado — este é o ponto de gating central do produto e deve ser aplicado de forma consistente em pesquisa, matching, propostas e chat.

| Capacidade | Sem subscrição / Expirada | Com subscrição ativa |
|---|:---:|:---:|
| Criar conta / completar perfil | ✅ | ✅ |
| Configurar categorias e zonas | ✅ | ✅ |
| Manter histórico e dados registados | ✅ | ✅ |
| Aparecer em pesquisas | ❌ | ✅ |
| Ser incluído no matching / receber pedidos | ❌ | ✅ |
| Enviar propostas | ❌ | ✅ |
| Contactar clientes (chat) | ❌ | ✅ |
| Ser recomendado pelo sistema | ❌ | ✅ |

**Semântica de expiração.** Ao expirar a subscrição: o perfil permanece registado, o histórico permanece disponível, o prestador deixa de ser visível, deixa de entrar no matching, deixa de poder enviar propostas e o chat de novas conversas é bloqueado. **Recomendação:** conversas já em curso à data da expiração ficam em modo *read-only* para o prestador (evita cortar negociações a meio e reduz churn), enquanto novas conversas são bloqueadas — este comportamento deve ser explícito no produto.

### 3.4 Planos

O MVP suporta **planos mensais**. Estrutura de referência:

| Plano | Preço/mês | Benefícios |
|---|---|---|
| Starter | 500 MZN | Até 3 categorias e 2 zonas |
| Professional | 1 200 MZN | Categorias e zonas ilimitadas |
| Premium | 2 500 MZN | Maior destaque, prioridade nas pesquisas, selo Premium |

Valores iniciais (migração); a partir daí, **preço, nome, limites, *ranking boost*, selo e ativo são geridos pelo administrador** em `/v1/admin/subscription-plans`, sem deploy e com auditoria (ADR-0019). Moeda fixa `MZN`. Um subscritor paga sempre o **preço acordado** no *checkout*: mudar o preço do plano só afeta subscrições novas; mudar limites, *boost* ou selo afeta todos os subscritores do plano.

**Decisão de MVP.** Basta **um único plano ativo** no arranque, mas o modelo de dados deve suportar múltiplos planos e *feature limits* desde já (§9), para não exigir migração de esquema quando os planos forem introduzidos. Os limites (nº de categorias, nº de zonas, prioridade de ranking, selo) devem ser **dados configuráveis no plano**, não constantes no código.

### 3.5 Objetivos de negócio (mensuráveis)

- Encontrar profissionais próximos e ativos — *time-to-first-proposal* baixo.
- Comparar propostas de forma normalizada (preço, prazo, reputação).
- Reduzir fricção de contratação — *time-to-hire* baixo.
- Aumentar confiança via avaliações verificadas (só quem teve serviço concluído avalia).
- Criar receita recorrente previsível (MRR) via subscrições.

---

## 4. Requisitos Funcionais

### 4.1 Personas e capacidades

**Cliente:** registo/login (via Keycloak), recuperação de password (Keycloak), gestão de perfil, gestão de moradas, criação de pedidos, upload de fotografias, acompanhamento de propostas, chat, avaliações, histórico.

**Prestador:** perfil profissional e de empresa, portfólio, fotografias, certificações, categorias, zonas de atuação, agenda/disponibilidade, receção de pedidos, envio de propostas, chat, avaliações, histórico, gestão da subscrição.

**Administrador:** gestão de utilizadores e prestadores, gestão de categorias e zonas, gestão de planos, gestão de pagamentos, aprovação de perfis, moderação, auditoria, estatísticas.

### 4.2 Fluxo principal (happy path)

1. **Cliente** cria pedido → escolhe categoria → define localização → descrição → fotografias → publica.
2. **Sistema (Matching)** seleciona prestadores que cumprem **todos** os critérios: subscrição ativa **E** cobrem a zona **E** trabalham a categoria **E** perfil ativo/aprovado. Emite notificação a esses prestadores.
3. **Prestador** analisa, conversa e envia proposta.
4. **Cliente** recebe várias propostas, compara, conversa e aceita uma.
5. **Serviço:** agendamento → execução → conclusão → avaliação (bilateral).

> A aceitação de uma proposta **não** implica exclusividade automática de fecho das restantes: recomenda-se transitar as restantes propostas para `SUPERSEDED` (informativo) quando o pedido passa a `CONFIRMED`, mantendo-as auditáveis (§4.4).

### 4.3 Máquina de estados — `ServiceRequest`

```
DRAFT ──publicar──▶ PUBLISHED ──1ª proposta──▶ IN_NEGOTIATION ──aceitar proposta──▶ CONFIRMED
  │                    │                              │                                  │
  │                    └──────────────────────────────┴───────────► CANCELLED           ▼
  └──► CANCELLED                                                                     IN_PROGRESS
                                                                                         │
                                                                                         ▼
                                                                                     COMPLETED
```

Transições válidas (guardas resumidas):

| De | Para | Guarda |
|---|---|---|
| DRAFT | PUBLISHED | Campos obrigatórios preenchidos; cliente autenticado |
| PUBLISHED | IN_NEGOTIATION | Existe ≥1 proposta `SENT` |
| IN_NEGOTIATION | CONFIRMED | Cliente aceita uma proposta |
| PUBLISHED / IN_NEGOTIATION | CANCELLED | Ação do cliente ou admin; sem serviço em execução |
| CONFIRMED | IN_PROGRESS | Marcação/agenda ativada |
| IN_PROGRESS | COMPLETED | Confirmação de conclusão |
| COMPLETED | — | Terminal; habilita avaliação |

### 4.4 Máquina de estados — `Proposal`

```
SENT ──cliente aceita──▶ ACCEPTED
  │
  ├──prestador cancela──▶ CANCELLED
  ├──cliente rejeita────▶ REJECTED
  └──validade expira────▶ EXPIRED
Quando o pedido é CONFIRMED por outra proposta: SENT ──▶ SUPERSEDED
```

Cada proposta tem: preço, descrição, prazo (dias/data), validade (data-limite). **Recomendação:** um pedido admite **no máximo uma proposta ativa por prestador** (constraint única `(request_id, provider_id)` sobre propostas em estado não-terminal); reenviar substitui a anterior por versão.

### 4.5 Estados de subscrição — ver §12. Estados de agenda/`Booking` — ver §13.

### 4.6 Restantes funcionalidades

- **Autenticação:** delegada a Keycloak (login, registo, recuperação de password, verificação de email e MFA fora de alcance enquanto vigorar o ADR-0012). O BFF recolhe as credenciais no web e na app (ADR-0012, ADR-0021). O backend **não** emite nem valida credenciais próprias (§8).
- **Catálogo:** categorias e subcategorias hierárquicas; pesquisa e filtros.
- **Chat:** mensagens, fotografias, documentos, emojis, notificações.
- **Agenda:** disponibilidade, marcações, lembretes.
- **Avaliações:** classificação (1–5), comentários, histórico. **Só avalia quem teve um `Booking` em `COMPLETED`** (avaliação verificada). São **bilaterais**: cliente avalia prestador e prestador avalia cliente sobre a mesma marcação, cada um uma só vez (§9.2).
- **Notificações:** push (FCM) e email.

---

## 5. Requisitos Não-Funcionais (NFR)

> Alvos de referência para o MVP e primeiros meses. Devem ser tratados como *SLOs* e verificados por métricas (§17).

### 5.1 Desempenho

- Latência de leitura (listagens, pesquisa) **p95 < 300 ms**, **p99 < 800 ms** (excluindo geocoding externo).
- Latência de escrita (criar pedido/proposta) **p95 < 500 ms**.
- Entrega de notificação de novo pedido a prestadores elegíveis **< 5 s** (via evento assíncrono).
- Geocoding e matching não devem bloquear a resposta HTTP de publicação: **matching é assíncrono** (evento `RequestPublished`).

### 5.2 Escalabilidade

- Backend **stateless** (sem sessão HTTP local) → escala horizontal atrás de load balancer.
- Estado partilhado (rate limiting distribuído, cache, relay de WebSocket) externalizado em **Redis** quando houver >1 instância (ver ADR-06).
- Base de dados como primeiro gargalo esperado: índices adequados (§9.4), *connection pool* (HikariCP) dimensionado, réplicas de leitura como evolução.

### 5.3 Disponibilidade e resiliência

- Alvo MVP **99,5%** (janela de manutenção permitida); evoluir para 99,9%.
- *Timeouts* e *circuit breakers* em toda a integração externa (Keycloak, geocoding, gateway de pagamentos, S3, FCM) — Resilience4j.
- Idempotência obrigatória em webhooks de pagamento e em operações de escrita sensíveis (§12.4).
- *Graceful degradation:* falha de geocoding externo → fila de *retry*; falha de FCM → fallback para email.

### 5.4 Segurança

Ver §8 (detalhe). Requisitos transversais: TLS em todo o lado, princípio do menor privilégio, validação e *sanitização* de todos os inputs, *rate limiting*, auditoria de ações sensíveis, conformidade RGPD.

### 5.5 Observabilidade

- **Logs** estruturados em JSON com *correlation id* (propagado do gateway ao evento assíncrono).
- **Métricas** via Micrometer → Prometheus; dashboards por módulo e por SLO.
- **Tracing** distribuído (OpenTelemetry) cobrindo HTTP + processamento de eventos.
- **Health/readiness** via Spring Boot Actuator.

### 5.6 Manutenibilidade

- Fronteiras de módulo verificadas em teste (Spring Modulith `ApplicationModules.verify()`).
- Cobertura de testes com foco em domínio e fluxos de estado (§17).
- Migrações versionadas (Flyway), *zero* alterações manuais de esquema.

### 5.7 Privacidade / RGPD

Base legal por finalidade, minimização de dados, direito ao apagamento e à portabilidade, retenção definida, PII cifrada em repouso pelo fornecedor de storage/DB, separação entre identidade (Keycloak) e dados de domínio (§18).

---

## 6. Arquitetura de Software

### 6.1 Estilo: Modular Monolith (Spring Modulith)

Uma única aplicação deployável, internamente particionada em **módulos de aplicação** com fronteiras verificadas em tempo de teste. Cada módulo:

- Expõe uma **API pública mínima** (interfaces/serviços e DTOs) e mantém o resto *package-private*.
- Integra-se por **chamada à API pública** (síncrona) ou por **evento de domínio** (assíncrona, preferida para efeitos colaterais). **Nunca escreve** em tabelas de outro módulo; a **leitura** só é permitida nos casos enumerados no **ADR-0010** (consultas de conjunto em `matching`, `search` e `billing`), porque `ApplicationModules.verify()` não a consegue verificar.
- É candidato a extração futura para serviço próprio sem reescrita do domínio.

### 6.2 Vista de contexto (C4 nível 1, textual)

```
   ┌───────────┐   ┌────────────────┐   OIDC    ┌────────────┐
   │ SPA React │   │  App Flutter   │  OAuth2   │  Keycloak  │
   │  (web)    │   │ (iOS+Android)  │ ────────▶ │   (IdP)    │
   └─────┬─────┘   └───────┬────────┘   +PKCE   └─────┬──────┘
         │                 │                          │ JWKS
         └──── Bearer JWT ─┴──── HTTPS ───┐           │
                                          ▼           ▼
          ┌──────────────────────────────────────────────┐
          │  Backend ServiMatch (Spring Boot + Modulith)   │
          │  OAuth2 Resource Server                        │
          │  users │ providers │ requests │ proposals │... │
          └──┬───────┬───────┬────────┬────────┬───────────┘
             │       │       │        │        │
        PostgreSQL Redis  Object   Geocoding  FCM / SMTP
        (+PostGIS)        Store    (Nominatim) (push iOS/Android
                          (S3/R2)      │        /web + email)
                                  Payment Gateway
                           (iMaliWay: M-Pesa/e-Mola/mKesh)
```

Ambos os clientes (web e mobile) são consumidores da **mesma API REST** e autenticam contra o **mesmo Keycloak**, diferindo apenas no fluxo de obtenção/armazenamento de tokens (web: BFF com cookie, §8.3; mobile: tokens obtidos através do BFF, com a RFC 8252 como recurso, sempre com *secure storage*, §8.3.1 / ADR-0009 e ADR-0021).

### 6.3 Módulos e dependências permitidas

Cada módulo é um pacote `pt.servimatch.modules.<nome>` com `package-info.java`
anotado com `@ApplicationModule` (propriedade do `backend-platform`, §15.2). A
coluna "Depende de" lista **dependências de tipos Java** — as únicas que
`ApplicationModules.verify()` consegue verificar; o acesso de leitura a tabelas
de outro módulo é uma questão à parte, decidida no **ADR-0010**.

| Módulo | Responsabilidade | Depende de (API pública) | Publica eventos | Estado |
|---|---|---|---|---|
| `users` | contas, papéis, moradas; ligação `keycloak_sub` ↔ `User` (provisionamento *just-in-time*) | — | — | implementado |
| `providers` | perfil profissional, empresa, portfólio, categorias e zonas de atuação; limites do plano (ADR-0019) | `users`, `billing`, `categories`, `uploads`, `geo` | — | implementado |
| `requests` | pedidos, imagens, máquina de estados (§4.3) | `users`, `uploads`, `categories`, `providers`, `matching`, `geo` | `RequestPublished` | implementado |
| `proposals` | propostas e máquina de estados (§4.4) | `users`, `providers`, `requests` | `ProposalSent`, `ProposalAccepted` | implementado |
| `bookings` | marcações criadas a partir de proposta aceite (§13) | `users`, `providers`, `requests`, `proposals` | — (`BookingCompleted` previsto) | implementado |
| `reviews` | avaliações verificadas (só sobre `Booking` `COMPLETED`) | `users`, `providers`, `bookings` | — (`ReviewSubmitted` previsto) | implementado |
| `geo` | catálogo de divisões administrativas (`AdminDivisions`: províncias e distritos, ADR-0017 D2; `GET /v1/regions`) e fragmento SQL de cobertura partilhado (`CoverageSql`, §10.3); geocodificação por implementar | — | — | implementado |
| `matching` | predicado de elegibilidade prestador↔pedido (§10.3); visibilidade pelo fragmento publicado por `billing` (`SubscriptionVisibilitySql`) | `geo`, `billing` | — | implementado |
| `search` | pesquisa de prestadores sobre PostgreSQL FTS (ADR-0005); visibilidade pelo mesmo fragmento de `billing` | `geo`, `billing` | — | implementado |
| `billing` | planos, preço acordado e ciclo de vida da subscrição (§12); publica o literal único de visibilidade | — | `SubscriptionActivated`, `SubscriptionPastDue`, `SubscriptionChargeRequested`, `SubscriptionCancelled` (interface nomeada `events`) | implementado |
| `payments` | *port* `PaymentGateway`, `SubscriptionCharging`, webhooks idempotentes, reconciliação (ADR-0018; ADR-0007 substituído) | `billing`, `providers`, `users` | — | implementado |
| `categories` | catálogo e subcategorias (`GET /v1/categories`) | — | — | implementado |
| `chat` | conversas e mensagens (§11.3) | `users`, `requests`, `proposals` (inclui evento `ProposalAccepted`), `uploads`, `providers` | — (`MessageSent` previsto) | implementado (REST; STOMP por implementar) |
| `uploads` | emissão de URL assinado, validação por *magic bytes*, confirmação de `imageId` (§11.2) | `users` | — | implementado |
| `notifications` | push (FCM/APNs) e email, preferências, `DeviceToken` multi-dispositivo | `users`, `proposals`, `providers`, `billing::events` | — | implementado (`DeviceToken` e *listeners*; envio real por ligar — despacho por log) |

Fora de `modules/` ficam `pt.servimatch.platform.**` e `pt.servimatch.config.**`
(erros, idempotência, *rate limiting*, correlação, segurança, registo de
eventos) — infraestrutura transversal, não domínio. `GET /v1/app/version-status`
vive em `platform/appversion` e **não** é módulo: as regras são configuração e
não têm tabela.

**Correspondência com a versão anterior deste documento.** A tabela acima
substitui uma lista de módulos planeados que nunca chegou a existir com esses
nomes. Para quem leu a versão anterior:

- `subscriptions` → **`billing`**. Mesmo âmbito (planos + ciclo de vida); o nome
  mudou para não colidir com o recurso `/v1/subscriptions` da API.
- `schedule` → **`bookings`**, mas **só a parte de marcações**. *Disponibilidade
  do prestador* e *lembretes* não existem em módulo nenhum: estão **por
  implementar** (os lembretes dependem de `notifications`).
- `common` → **não existe como módulo**. O que lá estava previsto vive em
  `pt.servimatch.platform.**`, fora da árvore de módulos.
- `auth` (adapter) → **não existe como módulo**. O mapeamento identidade↔domínio
  está repartido entre `platform/security` (validação de audiência, conversão de
  *roles* do Keycloak) e `users` (provisionamento JIT por `keycloak_sub`). Não há
  evento `UserProvisioned` — nenhum consumidor o pediu.
- `customers` → **não existe e não foi renomeado**. O perfil de cliente é o
  próprio `User`; não apareceu atributo que justificasse tabela e módulo
  próprios. Se aparecer, é módulo novo, não um renomear deste.
- `admin` → **por implementar**, sem agente atribuído; faseado para depois do MVP
  (§19.3, fase 5). As capacidades de administração descritas em §4.1 continuam
  válidas como requisito.
- Eventos previstos que **não** são publicados hoje: `UserRegistered`,
  `ProviderActivated`/`ProviderDeactivated`, `RequestConfirmed`/`RequestCancelled`
  (a confirmação viaja em `ProposalAccepted`), `PaymentSucceeded`/`PaymentFailed`
  (`payments` atua sobre `billing` por chamada síncrona a `SubscriptionLifecycle`).
  Não foram removidos do plano — simplesmente ainda não têm consumidor, e um
  evento sem consumidor é código morto com custo de manutenção.

**Padrão de integração-chave.** `requests` publica `RequestPublished` na mesma
transação da transição `DRAFT → PUBLISHED`. O consumo assíncrono
(`@ApplicationModuleListener`, transacional e assíncrono por omissão no Spring
Modulith) mantém a publicação do pedido rápida e desacoplada, e o *Event
Publication Registry* garante reentrega após falha.

**Estado real do acoplamento (a corrigir, não a normalizar).** O único *listener*
em produção é `bookings` sobre `ProposalAccepted`. `matching` expõe o predicado
como API pública síncrona (`MatchingApi`) e **ainda não tem consumidor nenhum**:

- `search` aplica o filtro geográfico usando diretamente o fragmento
  `geo.CoverageSql`, não `MatchingApi` — legítimo, é o mesmo fragmento partilhado,
  mas as regras não-geográficas ficam duplicadas nos dois módulos;
- `GET /v1/providers/me/requests` (§11.2, "pedidos **elegíveis** recebidos") já
  aplica categoria (pré-filtro na consulta paginada) e cobertura geográfica em
  lote. Continua, porém, a **não** validar subscrição: o *gate* de entrada chama
  `ProvidersApi.checkEligibility`, que até ao ADR-0011 nunca consultava
  `billing`. Corrigido por esse ADR (P1 verdadeira em `checkEligibility` + P1
  também no predicado de lote, como defesa em profundidade);
- o *listener* de `RequestPublished` que seleciona e notifica prestadores
  elegíveis chega com `notifications`, na Onda 1b — sem canal de notificação não
  teria efeito observável.

### 6.4 Consistência transacional

- Escrita e publicação de evento na **mesma transação** local; entrega do evento após *commit*.
- Para o efeito assíncrono, usar o **Event Publication Registry** do Spring Modulith (tabela de eventos publicados) para garantir *at-least-once* e reentrega após falha/reinício — evita perder notificações de matching.
- Handlers assíncronos devem ser **idempotentes**.

**Consistência eventual assumida: aceitar proposta → criar `Booking`.**
`ProposalAccepted` **não transporta `bookingId`**. A `Booking` é criada pelo
módulo `bookings` a reagir ao evento, não por chamada síncrona a partir de
`proposals`: essa direção síncrona fecharia um ciclo `proposals ↔ bookings`
(`bookings` já depende de `proposals` para resolver participantes) e faria falhar
`ApplicationModules.verify()`. Consequências que os clientes têm de tratar:

- há uma janela — tipicamente de milissegundos, mas sem garantia — entre a
  proposta ficar `ACCEPTED` e a `Booking` existir; a resposta de
  `POST /v1/proposals/{id}/accept` não pode prometer o `bookingId`;
- o consumidor tem de ser idempotente (entrega *at-least-once*); em `bookings`
  isso é garantido pelo índice único `uq_booking_proposal_id`, não por
  verificação em memória;
- `chat` (Onda 1b) cria a `Conversation` a partir do **mesmo** evento e herda a
  mesma janela — o que reforça a escolha: o custo paga-se uma vez e serve os dois.

---

## 7. Decisões Arquiteturais (ADRs)

### ADR-01 — Modular Monolith em vez de microserviços
**Contexto:** produto novo, equipa pequena, volume incerto. **Decisão:** Spring Modulith, monolito modular deployável como unidade única. **Consequências:** menor custo operacional e cognitivo, transações locais simples, *refactoring* de fronteiras barato; em troca, escala de organização/deploy limitada — mitigada pela disciplina de módulos e eventos que permite extração futura. **Alternativa rejeitada:** microserviços desde o início (complexidade de rede, transações distribuídas e observabilidade não justificada pelo volume).

### ADR-02 — Identidade delegada a Keycloak (OAuth2/OIDC)
**Contexto:** a spec original misturava JWT próprio + Spring Security + BCrypt **e** Keycloak. **Decisão:** **Keycloak é o único IdP**; o backend é *OAuth2 Resource Server* e não gere passwords, hashing, emissão/rotação de tokens nem *brute-force*. **Consequências:** menos superfície de segurança no código próprio, MFA/verificação de email/políticas de password prontas, SSO futuro trivial; em troca, uma dependência de infraestrutura a operar (HA, backups do realm). **Alternativa rejeitada:** JWT gerido no backend (mais código sensível de auth a manter e auditar). Detalhe em §8.

### ADR-03 — Versão do stack backend (Spring Boot 3.5 vs 4.x)
**Contexto:** em julho/2026 coexistem **Spring Boot 3.5.x** (linha madura, ex. 3.5.13) e **Spring Boot 4.1** GA (Spring Framework 7, baseline Java 17+), com **Spring Modulith 2.1** alinhado ao ecossistema mais recente. **Decisão (fechada):** a baseline do projeto é **Spring Boot 3.5.x + Spring Modulith 1.4.x + Java 21 LTS**, fixada no `pom.xml` e não alterável sem ADR substituto. **Racional:** um MVP não deve absorver risco de *early adoption* no framework base; a atualização para 4.x é incremental e fica planeada, com critérios de saída explícitos (compatibilidade verificada dependência a dependência, MVP estabilizado, suíte de integração a cobrir auth/geo/pagamentos, ou aproximação do fim de suporte da linha 3.5.x). **Alternativa rejeitada:** arrancar em Boot 4.1 + Modulith 2.1 — defensável para quem privilegie longevidade sobre previsibilidade de prazo, mas troca risco conhecido por risco de ecossistema durante a construção do produto. Detalhe e critérios em `docs/adr/0003-versao-stack-backend.md`. *(Confirmar a matriz de compatibilidade nas fontes em §21 antes de fixar as versões exatas.)*

### ADR-04 — Geolocalização e matching com PostGIS
**Decisão:** modelar zonas de atuação com **PostGIS** (`geography(Point)` + raio, ou regiões administrativas — o **distrito** moçambicano desde o ADR-0017), matching por `ST_DWithin` com índice GiST — **na forma medida em §10.3**: a escrita ingénua do predicado, com o raio a vir de uma coluna, não ativa o índice. **Racional:** matching por proximidade é requisito central; PostGIS é a ferramenta correta e evita reinventar cálculo geoespacial. **Não é overengineering** — é a base natural sobre PostgreSQL. Detalhe em §10.

### ADR-05 — Pesquisa: PostgreSQL FTS primeiro
**Decisão:** *full-text search* nativo do PostgreSQL (`tsvector` + índice GIN, `pg_trgm` para *fuzzy*) no MVP; OpenSearch/Elasticsearch só quando os requisitos de relevância/escala o exigirem. **Racional:** evita operar um segundo *datastore* prematuramente.

### ADR-06 — Redis condicional
**Decisão:** Redis **opcional em single-instance**, **obrigatório em multi-instance** para *rate limiting* distribuído (Bucket4j), cache e relay de WebSocket. **Racional:** não pagar custo operacional antes de escalar horizontalmente.

### ADR-07 — Estratégia de pagamentos multi-gateway *(substituído pelo ADR-0018)*
Decisão histórica para o mercado português (gateways portugueses e cartão). Substituída pelo ADR-18 quando o mercado passou a Moçambique; mantém-se dela a *port* `PaymentGateway` e os requisitos de webhook.

### ADR-08 — Aplicação móvel Flutter (app única, *fast-follow*)
**Decisão:** uma só app Flutter para Cliente e Prestador, iOS + Android, sobre a mesma API REST; a UI adapta-se ao *role*, em *fast-follow* ao web. **Racional:** a diferença Cliente/Prestador é de UX e de *gating*, não de domínio — o ADR rejeita duas apps **no arranque**, o que deixa a separação em aberto se a UX do prestador divergir de forma significativa (gatilho de reavaliação, não decisão tomada). Ver §14.2 e `docs/adr/0008-app-movel-flutter.md`.

### ADR-09 — Autenticação de clientes nativos (RFC 8252 + PKCE)
**Decisão:** `flutter_appauth` com *external user-agent* (nunca webview embebido) e *secure storage* (Keychain/Keystore). Emendado pelo ADR-0021: registo e login passam pelo BFF e este fluxo fica como recurso. Ver §8.3.1 e `docs/adr/0009-autenticacao-clientes-nativos.md`.

### ADR-10 — Acesso a tabelas de outro módulo
**Decisão:** leitura SQL entre módulos permitida apenas nos casos enumerados (consultas de conjunto em `matching`, `search`, `billing`), com *javadoc* e teste de integração; escrita proibida sem exceção. **Motivo:** `ApplicationModules.verify()` só vê tipos Java, e o predicado central perderia o índice se passasse por chamadas por prestador. **Custo aceite:** acoplamento ao esquema que o compilador não deteta. Ver §6.1, §6.3, §10.3 e `docs/adr/0010-acesso-sql-entre-modulos.md`.

*ADR-11 a ADR-16: ver `docs/adr/README.md`.*

### ADR-17 — Mercado Moçambique
**Decisão:** Moçambique é o único mercado. Uma **quebra de contrato única** (remoção de `postalCode`, novo significado de `regionCode`, `MZN`), depois da qual a regra aditiva do ADR-0008 volta a valer. `regionCode` = **distrito** (P-code OCHA COD-AB, 161 distritos; fonte confirmada na adenda do ADR-0017), `provinceCode` = ISO 3166-2:MZ, bairro e referência em texto livre. NUIT adiado. Formatação `pt-MZ`, fuso `Africa/Maputo`, armazenamento em UTC, textos em português europeu. Ver `docs/adr/0017-mercado-mocambique.md`.

### ADR-18 — Pagamentos iMaliWay e renovação por push
**Decisão:** gateway único **iMaliWay** (M-Pesa, e-Mola, mKesh; iMali excluída até esclarecimento da Paytek) atrás da *port* `PaymentGateway`; renovação por **push USSD** conduzido por nós no fim do período, com **3 dias de graça** em `PAST_DUE` que **concedem visibilidade**, e `CANCELLED` se a graça se esgotar. Número pagador em `billing`, nunca em log. Ponto único de cobrança `SubscriptionCharging.charge`. Ver §12 e `docs/adr/0018-pagamentos-imaliway-e-renovacao-por-push.md`.

### ADR-19 — Gestão de planos pelo administrador
**Decisão:** preço, nome, limites, *boost*, selo e ativo editáveis pelo administrador; **preço acordado** mantido por subscrição; sem criação de planos; moeda fixa `MZN`. Limites de categorias e zonas aplicados **só a adições** (o excedente mantém-se), a partir do plano de uma subscrição `ACTIVE`/`PAST_DUE`; sem ela, os limites mais restritivos entre os planos ativos (adenda: D20, D32; D33 provisória). Ver §3.4 e `docs/adr/0019-gestao-de-planos-pelo-administrador.md`.

### ADR-21 — Registo e login nativos na app móvel
**Decisão:** formulários nativos; o BFF cria a conta, autentica e devolve os tokens à app por `/auth/native/**`. Emenda os ADR-0009 e ADR-0012 só nesse âmbito. Ver §8.3.1 e `docs/adr/0021-registo-de-conta-nativo-na-app-movel.md`.

---

## 8. Segurança

### 8.1 Modelo de identidade e autenticação

A segurança assenta em **Keycloak + OAuth2 + OpenID Connect**. Responsabilidades:

- **Keycloak (IdP):** registo, login, verificação de email, recuperação e políticas de password, **proteção contra força bruta**, MFA opcional, emissão de *access token* (JWT) e *refresh token*, rotação de tokens, gestão de sessões, mapeamento de *roles*.
- **Backend (Resource Server):** valida o *access token* (assinatura via **JWKS** do Keycloak, `iss`, `aud`, `exp`), extrai *authorities* das *roles* e autoriza os endpoints. **Não** guarda credenciais nem emite tokens.
- **BFF (client confidencial):** recolhe as credenciais do web e da app, apresenta-as ao Keycloak e cria contas pela Admin REST API (ADR-0012, ADR-0021). Guarda o *client secret*.
- **SPA:** formulários próprios, só fala com o BFF e nunca recebe tokens.

### 8.2 Fluxo (SPA)

```
1. A SPA envia email e password ao BFF (POST /auth/login, com CSRF).
2. O BFF autentica no Keycloak, server-to-server (ADR-0012 D3).
3. O BFF guarda os tokens na sessão do servidor e devolve só um cookie HttpOnly.
4. A SPA chama /api no BFF, que injeta o Authorization: Bearer.
5. O backend valida o JWT contra o JWKS do Keycloak e autoriza por role.
6. O BFF renova os tokens com rotação; a sessão tem duração máxima absoluta.
```

### 8.3 Armazenamento de tokens no browser — decisão de risco

**Problema:** `localStorage`/`sessionStorage` expõem tokens a XSS. **Opções:**

| Opção | Segurança | Complexidade | Nota |
|---|---|---|---|
| Tokens em memória + refresh rotation (SPA) | Média-alta | Baixa | Aceitável para MVP; perde sessão em *reload* (mitigado por *silent renew*) |
| **BFF (Backend-for-Frontend)** com cookie `HttpOnly`+`SameSite` | Alta | Média | Tokens nunca chegam ao JS; recomendado para dados sensíveis/pagamentos |
| Tokens em `localStorage` | Baixa | Baixa | **Rejeitado** |

**Decisão:** padrão **BFF** (ADR-0012). O BFF guarda os tokens no servidor e expõe à SPA uma sessão por cookie `HttpOnly`, `Secure`, `SameSite`, com CSRF token nas escritas. Nenhuma resposta ao browser contém tokens; `localStorage` está fora de questão.

### 8.3.1 Clientes nativos (mobile) — fluxo e armazenamento

Em apps nativas o modelo é **diferente e mais favorável** que no browser: segue-se a **RFC 8252 (OAuth 2.0 for Native Apps)**, mas o registo e o login normais passam pelo BFF (ADR-0021, no fim desta secção) e o fluxo abaixo fica como recurso.

- **Fluxo:** Authorization Code **+ PKCE** através do *system browser* (ASWebAuthenticationSession no iOS, Custom Tabs no Android) via **AppAuth** (`flutter_appauth`). **Nunca** um *webview* embebido (permite interceção de credenciais e é rejeitado pelas lojas/IdPs).
- **Armazenamento de tokens:** *refresh token* no **armazenamento seguro do SO** — **Keychain** (iOS) / **Keystore**/`EncryptedSharedPreferences` (Android) via `flutter_secure_storage`; *access tokens* de curta duração, com **refresh token rotation**.
- **Redirect URI:** preferir **App Links / Universal Links** (https reivindicado pela app) a *custom scheme*, para evitar sequestro do *redirect*.
- **Reforços opcionais** (dado o contexto de PII/pagamentos): *biometric unlock* para reabrir sessão, *certificate pinning*, deteção de *root/jailbreak*, e revogação de *refresh token* no logout.

Ao contrário do browser, um cliente nativo **pode** guardar tokens com segurança (armazenamento isolado por app + cifra do SO), pelo que o padrão BFF **não** é necessário para guardar a sessão no mobile. Detalhe e alternativas em **ADR-0009**.

**Registo e login na app (ADR-0021).** Os formulários são nativos e a app chama `/auth/native/**` no BFF, que cria a conta, autentica e devolve os tokens à app. O BFF também renova e revoga essas sessões. Com o interruptor do BFF desligado, a app oferece o login pelo browser (RFC 8252). Contas `ADMIN` são recusadas neste caminho. Usa um *grant* que a RFC 9700 §2.4 proíbe; os custos estão no ADR.

### 8.4 Autorização

- *Roles* de realm/cliente Keycloak: `CUSTOMER`, `PROVIDER`, `ADMIN`, mapeadas para `GrantedAuthority`.
- Autorização a dois níveis: **por role** (endpoint) e **por ownership** (o recurso pertence ao *principal*) — ex.: um cliente só vê/edita os seus pedidos; um prestador só as suas propostas. Verificação de *ownership* no serviço, nunca só no frontend.
- **Gating de subscrição** aplicado no backend como regra de domínio (não confiar no cliente): prestador sem subscrição ativa é excluído de matching, pesquisa, envio de propostas e chat novo.

### 8.5 Ligação identidade ↔ domínio

O `sub` (subject) do token Keycloak é a **chave estável** que liga a identidade ao registo `users` de domínio. No primeiro login válido, o backend faz *just-in-time provisioning* (cria o `User` local a partir das *claims*), emitindo `UserProvisioned`. PII mínima duplicada; a *source of truth* de credenciais é o Keycloak.

### 8.6 Controlos transversais

- **Rate limiting** (Bucket4j) por IP e por utilizador em endpoints sensíveis (login-adjacent, criação de pedidos/propostas, upload); distribuído via Redis em multi-instância.
- **Validação de uploads:** tipo MIME real (magic bytes, não extensão), tamanho máximo, contagem máxima, *re-encoding*/*stripping* de metadados (EXIF), *scan* antivírus opcional, nomes gerados server-side, servir por URLs assinadas com expiração. Nunca servir uploads a partir do domínio da app sem `Content-Disposition`/CSP adequados.
- **Cabeçalhos de segurança:** HSTS, CSP restritiva, `X-Content-Type-Options`, `Referrer-Policy`.
- **Auditoria:** log estruturado e imutável de ações sensíveis (login-adjacent, alterações de subscrição, moderação, acessos admin) com *actor*, *action*, *target*, *timestamp*, *correlation id*.
- **RGPD:** §18.
- **Segredos:** fora do repositório (variáveis de ambiente/secret manager); rotação periódica.

---

## 9. Modelo de Dados

### 9.1 Entidades principais

`User`, `Role`, `Address` (adiada — ver nota abaixo), `CustomerProfile`, `ProviderProfile`, `Company`, `Category`, `ProviderCategory`, `ProviderServiceArea`, `ServiceRequest`, `RequestImage`, `Proposal`, `Conversation`, `Message`, `Booking`, `Review`, `SubscriptionPlan`, `Subscription`, `Payment`, `Notification`, `DeviceToken`, `AuditLog`, `District` (referência, ADR-0017).

> **`Address` não está no schema v1.** A capacidade "gestão de moradas" (§4.1) mantém-se no roteiro, mas a tabela de moradas reutilizáveis **só é criada quando existir um endpoint que a leia ou escreva**. No contrato v1.0.0 a morada de um pedido é **embebida** em `ServiceRequest` (`address_text` + `location`), não referenciada por `id`: nada aponta para uma tabela de moradas. Criá-la agora não compra nada — é uma tabela nova, sem dados a migrar, pelo que adicioná-la mais tarde custa exatamente o mesmo. Não confundir com `DeviceToken`, que é criada em v1 porque o contrato **já** expõe `/v1/device-tokens`.

### 9.2 Campos-chave e relações (resumo)

**User** — `id (UUID)`, `keycloak_sub (único)`, `email`, `display_name`, `status`, `created_at`. 1–1 com `CustomerProfile` e/ou `ProviderProfile`; 1–N `Address` **quando esta entrar** (§9.1).

**ProviderProfile** — `id`, `user_id`, `company_id?`, `headline`, `bio`, `verified`, `approval_status`, `rating_avg`, `rating_count`. N–M com `Category` (via `ProviderCategory`); 1–N `ProviderServiceArea`. **Sem `visibility_state`** (removido pelo ADR-0011): a visibilidade resolve-se na leitura, a partir de `billing`. `approval_status` só transita por `PATCH /v1/admin/providers/{providerId}/approval` (ADR-0011 D7); `rating_avg`/`rating_count` são agregados de `reviews` e continuam **sem produtor em produção** — achado registado no ADR-0011 D9, por resolver.

**ProviderServiceArea** — `id`, `provider_id`, `mode` (`RADIUS` | `ADMIN_REGION`), `center geography(Point,4326)?`, `radius_m?`, `region_code?` (P-code de distrito, chave para `District`). Índice **GiST** sobre `center`.

**District** (referência, ADR-0017 D2) — `code` (P-code admin2 do OCHA COD-AB), `name`, `province_code` (ISO 3166-2:MZ). Criada e mantida por migração versionada (`V23`, 161 distritos e 11 províncias); a proveniência (conjunto, versão, SHA-256) está no cabeçalho da `V23` e na adenda do ADR-0017. Valida `region_code` à entrada (distrito inexistente → `400`).

**Morada no contrato** (ADR-0017) — `line1` (rua/avenida, bairro), `line2?` (ponto de referência), `city`, `regionCode` (distrito), `provinceCode` (ISO 3166-2:MZ, coerente com o distrito), `country` (`MZ`), `location`. **Sem código postal.** `docs/api/openapi.yaml` já descreve este modelo; a lista de províncias e distritos é exposta em `GET /v1/regions`.

**Category** — `id`, `parent_id?` (hierarquia), `slug`, `name`, `active`. FTS sobre `name`.

**ServiceRequest** — `id`, `customer_id`, `category_id`, `title`, `description`, `location geography(Point,4326)`, `address_text`, `urgency`, `availability`, `status`, `created_at`, `published_at?`. Índice GiST sobre `location`; GIN (`tsvector`) sobre `title+description`; índice sobre `(status, category_id)`.

**RequestImage** — `id`, `request_id`, `object_key`, `content_type`, `size_bytes`, `position`.

**Proposal** — `id`, `request_id`, `provider_id`, `price_cents`, `currency`, `description`, `lead_time_days`, `valid_until`, `status`, `created_at`. **Único** `(request_id, provider_id)` para propostas em estado não-terminal.

**Conversation** — `id`, `request_id`, `customer_id`, `provider_id`, `created_at`. **Message** — `id`, `conversation_id`, `sender_id`, `body`, `attachments[]`, `sent_at`, `read_at?`.

**Booking** — `id`, `proposal_id`, `scheduled_start`, `scheduled_end?`, `status`, `completed_at?`.

**Review** — `id`, `booking_id`, `author_id`, `target_id`, `rating (1..5)`, `comment`, `created_at`. **Único** `(booking_id, author_id)`, **não** `booking_id`: a avaliação é bilateral (§4.2, §4.6), logo a mesma marcação admite **duas** avaliações — uma por participante — mas nenhum autor avalia a mesma marcação duas vezes. É este duplicado por autor que o contrato rejeita com `409`. Constraints: `author_id <> target_id` e só se `Booking.status = COMPLETED`.

**SubscriptionPlan** — `id`, `code`, `name`, `price_cents`, `interval` (`MONTHLY`), `max_categories?`, `max_areas?`, `ranking_boost`, `has_badge`, `active`. (Limites como dados, não código; editáveis pelo administrador — ADR-0019. Moeda `MZN`.)

**Subscription** — `id`, `provider_id`, `plan_id`, `status`, `current_period_start`, `current_period_end`, `cancel_at_period_end`, preço acordado (`agreed_price_cents` + moeda, ADR-0019 D8), `payer_msisdn` (número pagador, PII — nunca em log, mascarado na API; ADR-0018 D5), `grace_ends_at?` (ADR-0018 D13). As colunas `gateway_*` dos gateways anteriores foram removidas (`V25`, ADR-0018 D3). Índice sobre `(status, current_period_end)` para *jobs* de expiração e renovação.

**Payment** — `id`, `subscription_id?`, `provider_id`, `amount_cents`, `currency`, `gateway`, `gateway_payment_id`, referência de cobrança nossa (12 caracteres alfanuméricos, `partner_transaction_id` no iMaliWay, gravada **antes** do pedido ao gateway), `status`, `created_at`, `raw_event_id` (idempotência). Índice único parcial: no máximo **um push vivo por (subscrição, ciclo)** (ADR-0018 D12).

**DeviceToken** — `id`, `user_id`, `token`, `platform` (`IOS` | `ANDROID` | `WEB`), `app_version`, `last_seen_at`, `created_at`. Suporta **múltiplos dispositivos por utilizador** para push (FCM/APNs); removido/invalidado no *logout*. Único sobre `(token)`; índice sobre `user_id`.

**AuditLog** — `id`, `actor_id`, `action`, `target_type`, `target_id`, `metadata (jsonb)`, `correlation_id`, `created_at`.

### 9.3 Notas de modelação

- **UUID** como PK (evita enumeração e facilita geração distribuída); `created_at`/`updated_at` em todas as entidades.
- **Dinheiro** em inteiros de menor unidade (`*_cents`) + `currency`; nunca `float`. Mercado monomoeda `MZN`: `*_cents` são **centavos de metical** (ex.: 1 200 MZN → `120000`). Apresentação `pt-MZ` (`1200,00 MTn`).
- **Datas** em UTC (`timestamptz`); apresentação e fronteiras de período dos *jobs* em `Africa/Maputo` (UTC+2, sem hora de verão) — ADR-0017 D10.
- **Enums de estado** persistidos como texto/`varchar` com *check constraint*, não *ordinal*.
- **Multi-tenant lógico** por *ownership* (não há tenants; é B2C), mas todas as *queries* de recurso filtram por dono.
- **PII** concentrada em poucas tabelas para facilitar apagamento RGPD.

### 9.4 Índices críticos

- GiST: `service_request.location`, `provider_service_area.center`.
- GIN (`tsvector`): `service_request` e `category` (FTS); `pg_trgm` para *fuzzy*.
- B-tree: `subscription (status, current_period_end)`, `proposal (request_id, provider_id)` único parcial, `user (keycloak_sub)` único, `payment (gateway, gateway_payment_id)` único.

---

## 10. Matching e Geolocalização

### 10.1 Geocoding

Moradas → coordenadas via **Nominatim (OpenStreetMap)**. **Risco operacional:** a instância pública do Nominatim impõe **1 req/s** e proíbe uso pesado; para produção é necessário **auto-hospedar** o Nominatim ou usar um fornecedor de geocoding com SLA. Geocoding deve ser **assíncrono e com cache** (a mesma morada não é geocodificada duas vezes) e **fora do caminho crítico** da publicação do pedido. Em Moçambique a cobertura de moradas do OpenStreetMap é desigual e não há código postal na morada (ADR-0017): razão adicional para o matching começar por distrito.

### 10.2 Modelo de cobertura do prestador

Dois modos, combináveis:

1. **Raio** — prestador define base (`center`) + `radius_m` (limitado a 100 km por *check constraint*, por razões de índice — §10.3). Match: `ST_DWithin(area.center, request.location, area.radius_m)`, **na forma de §10.3**, não literalmente assim.
2. **Regiões administrativas** — prestador seleciona **distritos** de Moçambique (`region_code` = P-code do distrito, validado contra `District`; ADR-0017 D2); o pedido traz o distrito da sua morada. Match: `request.region_code IN (áreas do prestador)`.

**Recomendação:** suportar ambos; **raio** dá melhor experiência (proximidade real) e **regiões** são mais intuitivas de configurar e independentes de geocoding preciso. No MVP, começar por **regiões administrativas** (determinístico, sem dependência forte de geocoding) e ativar **raio** assim que o geocoding self-hosted estiver estável.

### 10.3 Algoritmo de matching (assíncrono)

Ao receber `RequestPublished`:

```sql
-- forma real do predicado central (pt.servimatch.modules.geo.CoverageSql
-- + matching/internal/EligibilityRepository)
WITH candidates AS MATERIALIZED (          -- (2) não é opcional
    SELECT provider_id
    FROM provider_service_area
    WHERE (
            mode = 'RADIUS'
            AND ST_DWithin(center, :point, :maxRadiusM)   -- (1) pré-filtro constante
            AND ST_DWithin(center, :point, radius_m)      --     correção exata
          )
       OR (mode = 'ADMIN_REGION' AND region_code = :requestRegion)
)
SELECT p.id
FROM candidates c
JOIN provider_profile p ON p.id = c.provider_id
WHERE p.approval_status = 'APPROVED'
  AND EXISTS (SELECT 1 FROM subscription s                 -- ADR-0011: um só literal,
              WHERE s.provider_id = p.id                   -- publicado por billing
                AND ((s.status IN ('ACTIVE', 'PAST_DUE')   -- (forma ilustrativa; o literal
                      AND s.current_period_end >= now())   --  real é o fragmento de billing)
                     OR (s.status = 'PAST_DUE'             -- graça: ADR-0018 D13
                      AND s.grace_ends_at > now())))
  AND EXISTS (SELECT 1 FROM provider_category pc
              WHERE pc.provider_id = p.id AND pc.category_id = :category);
```

O `visibility_state = 'VISIBLE'` que aqui figurava foi **removido** pelo ADR-0011:
era uma cópia do estado da subscrição sem produtor, e a conjunção com ela anulava
o *grace period* de `PAST_DUE` prometido em §12.1. O conjunto de estados não é
reescrito à mão em cada consulta — é consumido do fragmento publicado por
`billing`, à imagem de `geo.CoverageSql`.

**Não simplificar esta consulta sem `EXPLAIN`.** A forma ingénua — um único
`ST_DWithin(center, :point, radius_m)` com o raio a vir da coluna — está
sintaticamente certa e **não usa o índice GiST**. Dois mecanismos independentes,
ambos medidos sobre 20 000 prestadores, sustentam a forma acima:

1. **Pré-filtro com raio constante.** `ST_DWithin` só ativa o índice quando o
   reescritor consegue construir a caixa de pesquisa `center && _st_expand(:point, d)`
   — o que exige `d` conhecido **no momento do planeamento**. Com o raio numa
   coluna, que varia por linha, isso é impossível: o plano mostra a condição
   apenas como `Filter`, nunca como `Index Cond` (~6700 buffers, sem poda
   espacial). Acrescentar um `ST_DWithin` redundante com um limite **constante**
   (`MAX_RADIUS_METERS` = 100 km) devolve o `Index Cond` (~2500 buffers, mesmo
   resultado). O limite é um pressuposto de correção — um prestador com raio
   maior seria excluído — e por isso está garantido pelo esquema:
   `CHECK (radius_m <= 100000)` em `provider_service_area` (migração V16).
2. **`MATERIALIZED` na CTE.** Sem o qualificador, o PostgreSQL pode embutir a CTE
   e reavaliar a condição geográfica **por linha externa**: `loops=17066` em vez
   de `loops=1` no nó de `provider_service_area`. O pré-filtro dá ao planeador
   uma estimativa de cardinalidade utilizável; o `MATERIALIZED` impede que essa
   estimativa seja desperdiçada por reavaliação repetida.

O teste de regressão verifica os **dois sinais separadamente por `EXPLAIN`**
(`Index Cond` com `_st_expand`, e `CTE Scan on candidates`), não por tempo de
execução — que varia com a máquina e não distingue as duas causas. A
documentação do PostGIS afirma que `ST_DWithin` "includes a bounding box
comparison that makes use of any indexes available", mas **não** cobre o caso do
raio por coluna; a afirmação (1) é empírica, deste repositório.

Ordenação para notificação/recomendação: `ranking_boost` do plano (Premium primeiro) → `rating_avg` → proximidade → aleatoriedade controlada (evita favorecer sempre os mesmos). Resultado alimenta `notifications` e a listagem de recomendação.

---

## 11. Contratos de API (essenciais)

### 11.1 Convenções

- REST/JSON, versionado por prefixo `/{api}/v1`.
- Autenticação `Authorization: Bearer <JWT>` (ou cookie de sessão via BFF).
- **Paginação** por cursor (`?limit=&cursor=`) nas listagens de grande cardinalidade; *page-based* aceitável para admin.
- **Erros** no formato **RFC 9457 (Problem Details)**: `type`, `title`, `status`, `detail`, `instance`, `errors[]`.
- Idempotência via header `Idempotency-Key` em `POST` sensíveis.

### 11.2 Endpoints de referência (não exaustivo)

| Método | Rota | Role | Descrição |
|---|---|---|---|
| POST | `/v1/requests` | CUSTOMER | Criar pedido (DRAFT) |
| POST | `/v1/requests/{id}/publish` | CUSTOMER | Publicar (dispara matching) |
| GET | `/v1/requests/{id}` | owner/ADMIN | Detalhe |
| GET | `/v1/providers/me/requests` | PROVIDER (ativo) | Pedidos elegíveis recebidos |
| POST | `/v1/requests/{id}/proposals` | PROVIDER (ativo) | Enviar proposta |
| POST | `/v1/proposals/{id}/accept` | CUSTOMER | Aceitar proposta → CONFIRMED |
| GET | `/v1/search/providers` | público/CUSTOMER | Pesquisa filtrada (só ativos) |
| POST | `/v1/conversations/{id}/messages` | participante | Enviar mensagem |
| POST | `/v1/subscriptions` | PROVIDER | Subscrever plano |
| POST | `/v1/webhooks/payments/{gateway}` | (assinatura) | Webhook de pagamento |
| POST | `/v1/bookings/{id}/complete` | participante | Concluir → habilita review |
| POST | `/v1/reviews` | participante | Avaliar (Booking COMPLETED) |
| POST | `/v1/uploads` | autenticado | Emitir URL pré-assinado + `imageId` |

**Uploads.** O ficheiro **nunca atravessa o backend**: `POST /v1/uploads` devolve um URL pré-assinado de utilização única e o `imageId` a referenciar depois em `imageIds`/`attachmentIds`. O `contentType` e o `contentLength` declarados fazem parte da assinatura — divergir invalida o `PUT`. A chave de armazenamento é gerada pelo servidor (o `fileName` do cliente é informativo, para impedir *path traversal*), e a verificação por *magic bytes* (§8.6) ocorre quando o `imageId` é associado a um recurso, o que dispensa um endpoint `/complete`. Um `imageId` nunca referenciado expira e é recolhido. Contrato completo em `docs/api/openapi.yaml` (`createUpload`).

**Lacunas conhecidas do contrato v1.0.0.** Construir o site expôs nove
capacidades que a UI precisa e que o contrato **ainda não expõe**: perfil público
completo do prestador (`GET /v1/providers/{id}`), lista de conversas
(`GET /v1/conversations`), subscrição atual (`GET /v1/subscriptions/me`), perfil
editável do prestador (`GET`/`PUT /v1/providers/me`), detalhe de `Booking`
(`GET /v1/bookings/{id}`), "os meus pedidos" (`GET /v1/requests` filtrado por
dono), "as minhas propostas", avaliações por prestador
(`GET /v1/reviews?targetId=`) e agregados do *dashboard* do prestador. Detalhe e
impacto em `web/site/README.md` § "O que falta ligar ao backend real"; em modo
HTTP real o site devolve `501` explícito em vez de inventar campos. **Isto é
entrada para o `api-contract`, não trabalho de frontend** — todas são adições, e
por isso compatíveis com a regra de evolução aditiva (§11.4, ADR-0008). Nada
disto está decidido de forma diferente: está por especificar.

### 11.3 Real-time (chat)

WebSocket **STOMP** sobre SockJS em `/ws`, autenticado por token no *handshake*; tópicos por conversa; mensagens persistidas em `Message`; entrega push (FCM) quando o destinatário está offline. Cliente web via `@stomp/stompjs`; cliente **mobile via `stomp_dart_client`** (WebSocket nativo, sem SockJS). Em multi-instância, *relay* externo (Redis/RabbitMQ) para *fan-out* entre nós (ADR-0006).

### 11.4 Versionamento e compatibilidade (crítico para mobile)

Com apps publicadas nas lojas, os clientes **não se atualizam instantaneamente** (revisão de loja + adoção pelo utilizador). Consequências obrigatórias:

- **Versionamento de API** por prefixo (`/v1`) e **evolução tolerante**: mudanças **aditivas**, nunca remover/reinterpretar campos existentes; depreciação por fases com janela de suporte.
- **Force-update:** endpoint `GET /v1/app/version-status` (ou header em cada resposta) que, dado `platform` + `app_version`, devolve `OK` | `UPDATE_RECOMMENDED` | `UPDATE_REQUIRED`. O cliente aplica *soft prompt* ou *hard gate*. Regras geridas por *feature flag*/config **sem** novo deploy do cliente.
- **Deep links / notificações:** App Links/Universal Links que abrem o ecrã correto (pedido, proposta, conversa) a partir de um push.
- **Contrato único:** especificação **OpenAPI** partilhada; geração de cliente Dart (ex.: `openapi-generator`/`retrofit`) e testes de contrato para impedir divergência entre web e mobile.

---

## 12. Subscrições e Pagamentos

### 12.1 Ciclo de vida da subscrição

```
(checkout) ──push──▶ PENDING ──SUCCESS──▶ ACTIVE
                       │  ▲
                       └──┘ push falhado ou expirado: continua PENDING (novo push possível; sem graça)

ACTIVE ──fim do período, push de renovação──▶ PAST_DUE (grace_ends_at = fim + 3 dias)
PAST_DUE ──SUCCESS com paidAt < grace_ends_at + tolerância (15 min)──▶ ACTIVE
          (período [fim anterior, fim anterior + 1 mês))
PAST_DUE ──graça + tolerância + margem (30 min) sem pagamento e sem cobrança por resolver──▶ CANCELLED
          (com cobrança por resolver: retido até graça + tolerância + 24 h; depois, cancela)
ACTIVE/PAST_DUE + cancel_at_period_end ──período terminado (sem push novo)──▶ CANCELLED
Estado terminal único da subscrição: CANCELLED (ADR-0018 D29, adenda 2)
SUCCESS depois de CANCELLED (ou fora da janela): registado e marcado para operações; não reativa
```

Renovação por **push** conduzido por nós (ADR-0018 D4/D14/D15): o gateway não renova sozinho. O prestador é avisado quando o push é enviado (evento de `billing` consumido por `notifications`). A falha da **primeira** cobrança não gera dívida: a subscrição fica `PENDING`. A não-renovação é declarada e retirada por *endpoint* próprio, não por página do gateway (ADR-0018; ADR-0015 D4 mantém-se).

**Fronteiras temporais da graça** (adenda do ADR-0018, D27–D30): a **visibilidade**
termina em `grace_ends_at`; o **pagamento** é aceite se `paidAt < grace_ends_at +
LATE_PAYMENT_TOLERANCE` (= TTL do push, 15 min), com `paidAt = min(instante
observado, expiração do push)`; o **cancelamento** só é consolidado pelo
`GraceExpiryJob` depois de `grace_ends_at + tolerância + CANCEL_MARGIN` (30 min)
**e** só se `payments` não tiver **cobrança por resolver** para a subscrição — push
vivo (`SUBMITTING`/`PENDING`) ou evento verificado ainda por aplicar dentro da janela
de reprocessamento (ADR-0018 D34). `billing` pergunta-o pela porta
`UnsettledChargeQuery`, declarada em `billing` e implementada só por `payments`, sem
dependência de módulo nova. A retenção tem teto: `grace_ends_at + tolerância +
CANCEL_HOLD_LIMIT` (24 h); passado ele, cancela-se e um pagamento posterior cai em
D16. A margem e a verificação de arranque (o arranque falha se a cadência da
reconciliação não couber na margem) ficam como segunda linha. Um push de renovação
só se abre dentro da **janela de cobrança de renovação** (`PAST_DUE` ∧ `now <
grace_ends_at`, `Subscription.renewalChargeWindowOpen`, D35) — regra da cobrança,
não de visibilidade, avaliada no relógio da aplicação como toda a cadeia de
cobrança. Até lá a API
pode devolver `PAST_DUE` com `graceEndsAt` já passado: **os clientes tratam
`graceEndsAt` no passado como graça terminada**. As constantes vivem só em
`BillingCalendar`. Não-renovação declarada durante a graça cancela no próximo ciclo
do `NonRenewalPeriodEndJob`; um push ainda vivo aprovado depois disso cai em D16.
Dois pagamentos `SUCCEEDED` do mesmo ciclo são ambos marcados para operações.

**Visibilidade do prestador (revisto pelo ADR-0011).** Não existe campo
`visibility_state`: a visibilidade **não é projetada** para `provider_profile`, é
**resolvida na leitura** a partir de `Subscription`. O predicado único (ADR-0011,
emendado pelo ADR-0018 D13) é
`(status ∈ {ACTIVE, PAST_DUE} ∧ current_period_end ≥ now − tolerância) ∨
(status = PAST_DUE ∧ grace_ends_at > now)` — a graça faz parte da definição, não é
uma exceção dos leitores —, publicado **só** por `billing`
(`SubscriptionVisibilitySql`, `SubscriptionLifecycle.isVisibilityEligible`).
`grace_ends_at` nulo nega. `CANCELLED` (e `PENDING`) nunca
concedem visibilidade. As transições continuam a ser disparadas por **webhooks** e
por um **job de expiração** (varre `current_period_end < now` para casos sem
webhook) — mas o job já **não** é o que separa quem paga de quem não paga: o
predicado compara o período na própria leitura, para que um job atrasado não deixe
ninguém a operar sem subscrição. O fim da graça é comparado **na leitura**
(um job atrasado não prolonga visibilidade); a transição `PAST_DUE → CANCELLED`
consolida o estado e publica o evento, em `billing`.

A versão anterior desta secção descrevia `visibility_state` como campo derivado
escrito por `billing` ao reagir aos eventos de subscrição. Esse produtor nunca
existiu, e a sua ausência desativou o *gating* por subscrição nos dois sentidos —
ver ADR-0011 para o diagnóstico e a decisão.

### 12.2 Gateway e métodos de pagamento (ADR-0018)

**iMaliWay** (Paytek) é o gateway único, atrás da *port* `PaymentGateway`. Métodos: `mpesa`, `emola`, `mkesh` — todos por **push USSD** ao número pagador, que o prestador aprova no telemóvel.

| Aspeto | Decisão |
|---|---|
| Recorrência | Nenhuma automática. Push por ciclo conduzido por nós (`SubscriptionPeriodEndJob`); `RECURRING` do *Pay-By-Link* não usado (pergunta à Paytek) |
| Montante | Sempre o **preço acordado** da subscrição (ADR-0019 D8); mínimo do gateway 10 MT |
| Número pagador | E.164 `+258 8[2-7]XXXXXXX`, validado à entrada; operador sugerido pelo prefixo e escolhido pelo prestador; nunca em log, mascarado na API |
| Ponto de cobrança | `payments.SubscriptionCharging.charge(subscriptionId)` — *checkout*, "pagar agora", renovação e reconciliação. Persistir antes de chamar; um push vivo por ciclo |
| *Port* | `requestCharge` / `receive` (verificação + *parsing* fundidos) / `status`; desfecho único `ChargeStatus` aplicado por um `ChargeOutcomeApplier` |
| TTL do push | Configurável, omissão 15 min, provisório até medição no sandbox (a omissão do gateway é 2 min) |
| Testes | ADR-0016 mantém-se; *fixtures* documentadas até haver capturas do sandbox, e **sem ativação em produção** antes disso |

Os gateways do mercado anterior (cartão via Stripe e os métodos locais portugueses via Eupago/IfthenPay, ADR-0007) foram **substituídos** e removidos do código e do schema (ADR-0018 D3). A carteira `imali` fica de fora até a Paytek esclarecer o endereçamento (ledger D22).

### 12.3 Webhooks — requisitos

- **Verificação de assinatura** do gateway antes de processar.
- **Idempotência:** persistir `raw_event_id`; ignorar duplicados (constraint única).
- Verificar também o ***timestamp*** do evento (iMaliWay: rejeitar acima de 5 minutos).
- Processar como **evento de domínio** (`PaymentSucceeded`/`PaymentFailed`) → atualizar `Subscription` (a visibilidade resolve-se na leitura; `visibility_state` não existe — ADR-0011).
- **Reconciliação:** job periódico compara estado local vs gateway (fonte de verdade do pagamento é o gateway); no iMaliWay, `status(ref)` sobre cobranças pendentes.

### 12.4 Antifraude e consistência

- Nunca ativar subscrição por evento não verificado do cliente; só por webhook autenticado do gateway.
- **Período de graça** de 3 dias em `PAST_DUE` após o push de renovação, durante o qual o prestador continua visível (ADR-0018 D13).

---

## 13. Chat, Agenda e Notificações

- **Chat:** §11.3. Anexos (fotos/documentos) via *object store* com URLs assinadas; validação de uploads (§8.6).
- **Agenda/`Booking`:** marcação a partir de proposta aceite (§6.4), com estados `CONFIRMED → IN_PROGRESS → COMPLETED` (ou `CANCELLED`/`NO_SHOW`); a conclusão habilita a avaliação. **Por implementar:** *disponibilidade* do prestador (calendário) e *lembretes* — os lembretes dependem de `notifications` e da publicação de `BookingCompleted`, que hoje não existe.
- **Notificações:** camada única que **subscreve eventos de domínio** e decide canal por preferências do utilizador — **FCM** (push, entregue a Android e iOS/APNs e web) e **email** (Spring Mail). Envia para todos os `DeviceToken` ativos do utilizador (multi-dispositivo); fila com *retry* e *fallback* push→email; *tokens* inválidos são removidos.

---

## 14. Stack Tecnológica

> Versões indicativas confirmadas em julho/2026; validar sempre a matriz de compatibilidade (fontes em §21).

### 14.1 Frontend (Web)

React 19, Vite, TypeScript, Tailwind CSS, shadcn/ui, React Router, TanStack Query, React Hook Form, Zod, cliente HTTP (Axios ou `fetch` + wrapper), **React Leaflet** (mapas), **oidc-client-ts / keycloak-js** (OIDC), Firebase Cloud Messaging (push web).

### 14.2 Frontend (Mobile — Flutter)

App única para **Cliente + Prestador**, **iOS + Android** a partir de um código base único.

- **Base:** Flutter (canal *stable*) + Dart.
- **Estado:** **Riverpod** (recomendado pela testabilidade e simplicidade) — *alternativa:* Bloc para equipas que já o dominam.
- **Navegação:** `go_router` (deep links, guards por *role*/subscrição).
- **Rede:** `dio` (interceptors para *auth*/refresh/retry) + `retrofit`; modelos imutáveis com `freezed` + `json_serializable`.
- **Autenticação:** `flutter_appauth` (OAuth2 Auth Code + PKCE, RFC 8252) + `flutter_secure_storage` (Keychain/Keystore). Ver §8.3.1 / ADR-0009.
- **Mapas:** `flutter_map` (tiles OpenStreetMap — consistente com o web/Leaflet) — *alternativa:* `google_maps_flutter`.
- **Push:** `firebase_messaging` (FCM; APNs no iOS via FCM) + `flutter_local_notifications`.
- **Chat em tempo real:** `stomp_dart_client` (STOMP sobre WebSocket).
- **Media:** `image_picker`, `cached_network_image`.
- **i18n:** `intl` + `flutter_localizations`; textos em português europeu, formatação `pt-MZ` (`MZN` → `MTn`) e fuso `Africa/Maputo` a partir de uma constante única (ADR-0017 D10).
- **Observabilidade:** Firebase Crashlytics e/ou Sentry.
- **CI/CD e distribuição:** Fastlane/Codemagic; **TestFlight** (iOS) e **Play Console** (Android); *beta* via Firebase App Distribution.
- **Testes:** `flutter_test`, `mocktail`, `integration_test`, *golden tests*.

### 14.3 Backend

Java 21 (LTS) — *alternativa:* Java 25 (LTS mais recente). **Spring Boot 3.5.x** (ADR-03), Spring Modulith, Spring Security (**OAuth2 Resource Server**), Spring Validation, Spring Data JPA, PostgreSQL + **PostGIS**, Flyway, Redis (condicional, ADR-06), Bucket4j (*rate limiting*), Resilience4j (resiliência), MapStruct, Lombok, Maven, Micrometer/OpenTelemetry (observabilidade). **Sem** JWT próprio/BCrypt (delegado a Keycloak).

### 14.4 Identidade

**Keycloak** (26.x) como IdP — OAuth2/OIDC, roles, MFA, *brute-force protection*.

### 14.5 Base de dados e armazenamento

PostgreSQL (+PostGIS). *Object store*: Amazon S3 / Cloudflare R2 (produção), **MinIO** (desenvolvimento) — API compatível com S3.

### 14.6 Pesquisa, mapas, comunicações

FTS PostgreSQL → OpenSearch/Elasticsearch (futuro). OpenStreetMap + **Nominatim** (geocoding, self-hosted em produção) + Leaflet. Spring Mail (email). FCM (push).

### 14.7 Pagamentos

*Port* `PaymentGateway` com um adaptador: **iMaliWay** (M-Pesa, e-Mola, mKesh por push USSD). Ver §12.2 e ADR-0018.

### 14.8 Deploy e infraestrutura

Web: Vercel. Mobile: **App Store** (iOS) e **Google Play** (Android), com pipeline Fastlane/Codemagic e canais de *beta* (TestFlight / Firebase App Distribution). Backend: Railway / Render / DigitalOcean / AWS. Containers: Docker + Docker Compose (dev). Keycloak, PostgreSQL, Redis, MinIO no `docker-compose` de desenvolvimento.

---

## 15. Estrutura de Código

### 15.1 Frontend (feature-based)

`web/` é um *workspace* com duas aplicações: **`web/site/`** (SPA React, a árvore
abaixo) e **`web/bff/`** (o *backend-for-frontend* que detém o cookie de sessão,
§8.3). As *features* implementadas hoje são `auth`, `categories`, `providers`,
`requests`, `proposals` e `subscriptions`; as restantes da árvore são o alvo.

```
site/src/
├── app/            # bootstrap, providers, config
├── assets/
├── components/     # UI partilhada (shadcn/ui)
├── features/
│   ├── authentication/   # integração OIDC
│   ├── customers/
│   ├── providers/
│   ├── requests/
│   ├── proposals/
│   ├── subscriptions/
│   ├── chat/
│   ├── notifications/
│   ├── reviews/
│   └── admin/
├── hooks/          # hooks partilhados
├── layouts/
├── lib/            # clientes (api, oidc, query)
├── pages/          # composição de rotas
├── routes/         # definição/guards de rota
├── services/       # chamadas à API por feature
├── store/          # estado global (mínimo; preferir TanStack Query)
├── types/
└── utils/
```

### 15.2 Backend (por módulo)

```
pt.servimatch
├── ServiMatchApplication
├── config/                 # SecurityConfig, EventsConfig, IdempotencyConfig, RateLimitConfig
├── platform/               # infraestrutura transversal (não é módulo de domínio)
│   ├── error/              # RFC 9457 Problem Details
│   ├── security/           # audiência, roles Keycloak, entry points
│   ├── idempotency/        # Idempotency-Key (memória ou Redis)
│   ├── ratelimit/          # Bucket4j (memória ou Redis)
│   ├── observability/      # correlation_id
│   ├── events/             # housekeeping do Event Publication Registry
│   └── appversion/         # GET /v1/app/version-status (por implementar)
└── modules/
    ├── users/  providers/  requests/  proposals/  bookings/  reviews/
    ├── geo/  matching/  search/
    ├── billing/  payments/
    └── categories/  chat/  uploads/  notifications/   # por implementar (Onda 1b)
```

O pacote de base é **`pt.servimatch`** (não `com.servimatch`) e os módulos vivem
sob `modules/`, não à raiz. A correspondência com os nomes da versão anterior
desta lista está em §6.3.

Cada módulo segue a mesma forma:

```
modules/<nome>/
├── package-info.java       # @ApplicationModule — propriedade do backend-platform
├── <Nome>Api.java          # API pública mínima (interface) + enums e eventos partilhados
├── <Evento>.java           # eventos de domínio: no pacote de topo, não em events/
├── web/                    # controladores e DTO expostos, quando os há
└── internal/               # serviço, repositório, linhas de tabela — package-private
```

**Eventos no pacote de topo, não em `events/`.** O Spring Modulith expõe por
omissão apenas o pacote de topo de um módulo como API pública; um subpacote
`events` exigiria `@NamedInterface` num `package-info.java` próprio. Só o
`backend-platform` escreve `package-info.java` (§6.3), pelo que a convenção
barata é a que está: `RequestPublished` e `ProposalAccepted` ao lado do `Api`.
`billing` usa hoje um subpacote `events/` — divergência conhecida, sem
consumidor externo até agora; uniformizar quando `notifications` os subscrever.

Tipos de integração inter-módulo ficam **públicos**; o resto **package-private**,
para que `ApplicationModules.verify()` tenha o que verificar. Note-se o que essa
verificação **não** cobre: dependências por SQL entre módulos — ver ADR-0010.

### 15.3 Mobile (Flutter, feature-first)

```
lib/
├── main.dart
├── app/            # bootstrap, router (go_router), tema, DI (Riverpod)
├── core/
│   ├── auth/       # AppAuth + secure storage (RFC 8252)
│   ├── network/    # dio, interceptors, retrofit, tratamento de erros
│   ├── config/     # ambientes, feature flags, version-status/force-update
│   └── push/       # firebase_messaging, deep links
├── shared/         # widgets, extensões, i18n
├── features/
│   ├── authentication/
│   ├── customer/         # fluxos do perfil Cliente
│   ├── provider/         # fluxos do perfil Prestador
│   ├── requests/
│   ├── proposals/
│   ├── subscriptions/
│   ├── chat/             # stomp_dart_client
│   ├── reviews/
│   └── notifications/
└── l10n/           # textos pt (ortografia europeia); formatação pt-MZ
```

A UI adapta-se ao *role* (Cliente vs Prestador) após login; a lógica de acesso a *features* de prestador respeita o **gating de subscrição** devolvido pelo backend (nunca decidido só no cliente).

---

## 16. Observabilidade e Operação

- **Logs** JSON com `correlation_id` propagado HTTP → evento → webhook.
- **Métricas** Micrometer → Prometheus; SLOs por §5.
- **Tracing** OpenTelemetry (HTTP + async).
- **Actuator** para health/readiness/liveness (integração com o orquestrador).
- **Migrações** Flyway em *startup* controlado (ou passo de CI/CD dedicado).
- **Backups**: PostgreSQL (PITR), realm do Keycloak, *object store* versionado.
- **Ambientes**: dev (Docker Compose) → staging → produção, com *secrets* geridos externamente.

---

## 17. Estratégia de Testes

| Nível | Foco | Ferramentas |
|---|---|---|
| Unitário | domínio, máquinas de estado, guardas, cálculos (preço, matching) | JUnit 5, AssertJ, Mockito |
| Módulo/fronteiras | verificação de fronteiras e documentação de módulos | **Spring Modulith** `ApplicationModules.verify()` + *docs* |
| Integração | JPA/PostGIS, FTS, repositórios, webhooks | **Testcontainers** (Postgres+PostGIS, Keycloak, Redis, MinIO) |
| Segurança | autorização por role e por *ownership*, gating de subscrição | Spring Security Test, MockMvc/WebTestClient |
| Contrato | API pública, webhooks de pagamento | testes de contrato / OpenAPI |
| E2E (crítico) | fluxo pedido→proposta→aceitação→review | Playwright (frontend) |

Prioridade: cobrir **transições de estado** e o **predicado de matching/gating** (regras de negócio de maior risco). Testes de integração usam Testcontainers para paridade com produção (PostGIS/Keycloak reais, não *mocks*).

---

## 18. RGPD e Compliance

- **Separação de responsabilidades:** credenciais e *source of truth* de identidade no **Keycloak**; dados de domínio na app, ligados por `keycloak_sub`.
- **Base legal por finalidade** e **minimização** (só o necessário).
- **Direitos do titular:** acesso, retificação, **apagamento** (com estratégia para dados ligados a histórico/faturação — anonimização em vez de *hard delete* onde a lei de retenção fiscal o exigir), **portabilidade** (export).
- **Retenção** definida por tipo de dado (ex.: pagamentos por obrigação fiscal; chat por período limitado).
- **Cifra** em repouso (DB/object store) e em trânsito (TLS).
- **Registo de tratamento** e **auditoria** de acessos a PII.
- **Consentimento** para notificações de marketing separado do funcional.

---

## 19. Âmbito do MVP e Faseamento

### 19.1 MVP (v1)

Registo/autenticação (Keycloak), perfis de cliente e prestador, catálogo de categorias, pedido com localização e fotografias, **matching por categoria + zona (regiões administrativas)**, propostas, chat, avaliações verificadas, **um plano de subscrição**, pagamento do plano (iMaliWay, push por carteira móvel), painel administrativo essencial, notificações por email. Push (FCM) pode entrar logo a seguir.

### 19.2 Cortes conscientes no MVP

- Matching por **raio/PostGIS** e geocoding self-hosted → v1.1 (começar por regiões).
- Múltiplos planos e *ranking boost* → dados já suportados, ativação comercial depois.
- OpenSearch, agenda avançada, MFA obrigatório → pós-MVP.
- **App móvel Flutter → *fast-follow* imediato após o MVP web**: não bloqueia o lançamento web e reutiliza o backend/API já validado. O contrato de API (versionamento + force-update, §11.4) e a entidade `DeviceToken` devem, porém, ser preparados **já no MVP** para não exigir migração quando o mobile arrancar. Ver ADR-0008.

### 19.3 Faseamento sugerido

1. **Fundações:** Keycloak + Resource Server, `users`, migrações, CI/CD, observabilidade base.
2. **Núcleo do marketplace:** categorias, pedidos, matching por região, propostas.
3. **Confiança e comunicação:** chat, avaliações, notificações.
4. **Monetização:** subscrições + pagamentos + gating.
5. **Admin e endurecimento:** moderação, auditoria, *rate limiting* distribuído, hardening de segurança.
6. **App móvel (fast-follow):** app Flutter (Cliente + Prestador, iOS + Android) sobre a API estabilizada — autenticação nativa (RFC 8252), push nativo, deep links, *force-update*, publicação nas lojas.

---

## 20. Evoluções Futuras

**Pagamentos cliente↔prestador com escrow**, videochamada, IA para recomendação de profissionais, pesquisa inteligente (OpenSearch + *ranking* aprendido), agenda integrada e Google Calendar, assinatura eletrónica de orçamentos, programa de fidelização, dashboard analítico para prestadores, campanhas promocionais. A par: extração seletiva de módulos (ex.: `notifications`, `chat`) para serviços próprios se o volume o justificar (ADR-0001). *(A app móvel Flutter deixou de ser evolução futura — passou a âmbito na v1.1, §14.2 / ADR-0008.)*

---

## 21. Riscos e Mitigações

| Risco | Impacto | Mitigação |
|---|---|---|
| Arranque *two-sided* (poucos prestadores → poucos clientes) | Alto | GTM focado na oferta; período promocional de subscrição; *seeding* por região/categoria |
| Renovação depende de o prestador aprovar o push todos os meses | Médio | Período de graça visível de 3 dias; aviso ao enviar o push; "pagar agora" na app (ADR-0018) |
| Gateway único (iMaliWay) e adaptador ainda sem capturas de sandbox | Médio-alto | *Port* `PaymentGateway` isola a troca; produção bloqueada até haver capturas (ADR-0016/0018); reconciliação por `status(ref)` |
| Fonte dos códigos de distrito por confirmar | Médio | Tabela de referência versionada; origem registada em `data/SOURCE.md` antes de a considerar definitiva (ADR-0017) |
| Limites/ToS do Nominatim público | Médio | Self-host do Nominatim ou fornecedor com SLA; cache de geocoding |
| Operação do Keycloak (HA, backups) | Médio | HA + backups do realm; testes de restauro; monitorização |
| XSS → roubo de token no SPA | Alto | Padrão BFF (cookie HttpOnly) ou tokens em memória; CSP; nunca `localStorage` |
| Fugas entre fronteiras de módulo | Médio | `ApplicationModules.verify()` em CI; revisão de dependências |
| Consistência de eventos (notificações perdidas) | Médio | Event Publication Registry (Modulith) + handlers idempotentes |
| Custo/complexidade prematura (microserviços, OpenSearch, Redis) | Médio | Adiar por ADRs 0001/0005/0006 até haver pressão real |
| Clientes móveis não atualizáveis à força (revisão de loja + adoção lenta) | Médio-alto | API versionada e **tolerante** + mecanismo de **force-update** (§11.4); nunca quebrar contrato existente |
| Divergência de comportamento entre web e mobile | Médio | Contrato **OpenAPI** único + testes de contrato; geração de cliente Dart |
| Roubo de token / dispositivo comprometido (mobile) | Médio | Secure storage (Keychain/Keystore), RFC 8252, refresh rotation, opções de biometria/pinning (ADR-0009) |
| Tempo/rejeição de revisão nas lojas (App Store/Play) | Médio | Canais de *beta* (TestFlight/App Distribution), *release* faseado, *feature flags* server-side |

---

## 22. Referências

- Spring Boot — releases e ciclo de vida: https://spring.io/projects/spring-boot ; endoflife.date: https://endoflife.date/spring-boot ; anúncio 3.5.13: https://spring.io/blog/2026/03/26/spring-boot-3-5-13-available-now/
- Spring Modulith — 2.1 GA: https://spring.io/blog/2026/06/11/spring-modulith-2-1-ga-2-0-7-and-1-4-12-released/ ; docs: https://docs.spring.io/spring-modulith/reference/
- Spring Security — OAuth2 Resource Server: https://docs.spring.io/spring-security/reference/servlet/oauth2/resource-server/index.html
- Keycloak — releases: https://www.keycloak.org/2026/07/keycloak-2670-released ; docs: https://www.keycloak.org/documentation
- OAuth 2.0 (RFC 6749): https://www.rfc-editor.org/rfc/rfc6749 ; PKCE (RFC 7636): https://www.rfc-editor.org/rfc/rfc7636 ; OIDC Core: https://openid.net/specs/openid-connect-core-1_0.html
- Problem Details (RFC 9457): https://www.rfc-editor.org/rfc/rfc9457
- PostGIS — `ST_DWithin`: https://postgis.net/docs/ST_DWithin.html ; PostgreSQL FTS: https://www.postgresql.org/docs/current/textsearch.html
- Nominatim — política de uso: https://operations.osmfoundation.org/policies/nominatim/
- iMaliWay — API (push, estado, webhooks): https://imaliway.co.mz/doc2/doc.html
- ISO 3166-2:MZ: https://www.iso.org/obp/ui/#iso:code:3166:MZ ; OCHA COD-AB Moçambique: https://data.humdata.org/dataset/cod-ab-moz ; IANA tz (`Africa/Maputo`): https://www.iana.org/time-zones
- Bucket4j: https://bucket4j.com ; Resilience4j: https://resilience4j.readme.io ; Testcontainers: https://testcontainers.com
- **Mobile:** Flutter: https://docs.flutter.dev ; OAuth 2.0 for Native Apps (RFC 8252): https://www.rfc-editor.org/rfc/rfc8252 ; flutter_appauth: https://pub.dev/packages/flutter_appauth ; flutter_secure_storage: https://pub.dev/packages/flutter_secure_storage ; flutter_map: https://pub.dev/packages/flutter_map ; firebase_messaging: https://pub.dev/packages/firebase_messaging ; stomp_dart_client: https://pub.dev/packages/stomp_dart_client ; Riverpod: https://riverpod.dev ; go_router: https://pub.dev/packages/go_router

---

*Documento de arquitetura de referência do ServiMatch. As decisões marcadas ADR são revisitáveis à medida que surgem dados de utilização; o desenho privilegia simplicidade e modularidade, mantendo um caminho de evolução incremental sem reescrita.*
