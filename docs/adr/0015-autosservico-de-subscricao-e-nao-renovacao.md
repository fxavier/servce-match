# ADR-0015: Autosserviço de subscrição delegado ao gateway, e não-renovação como facto, não como estado

- **Estado:** Parcialmente substituído por ADR-0018 (D1, D2, D3 e D5 — autosserviço Stripe; a não-renovação passa a endpoint próprio). D4 (não-renovação como facto, não estado) mantém-se
- **Data:** 2026-09-09
- **Decisores:** Equipa ServiMatch
- **Relacionado:** ADR-0007, ADR-0011, ADR-0014

## Contexto e Problema

O contrato expõe hoje `POST /v1/subscriptions`, `GET /v1/subscriptions/me` e
`GET /v1/subscription-plans`. **Não existe forma de um prestador cancelar a
subscrição nem de atualizar o meio de pagamento.** `SubscriptionLifecycle.cancel`
existe, mas só é alcançável por um `customer.subscription.deleted` recebido do
gateway ou pelo `PastDueSweepJob`.

Isto tem duas consequências:

- Um prestador que queira deixar de pagar só o consegue por via humana (alguém
  cancela no *dashboard* da Stripe).
- O motivo mais comum para uma subscrição saudável morrer — **cartão expirado** —
  não tem caminho de resolução no produto. O prestador cai em `PAST_DUE`, a
  janela esgota-se, e perde visibilidade sem nunca ter tido onde corrigir o
  cartão.

Ao mesmo tempo, `gateway_customer_id` **nunca é preenchido**: o adaptador lê
`customer` da resposta de *criação* da *Checkout Session*, onde ainda é `null`
(a Stripe associa o cliente quando a sessão é concluída), e `parseEvent` não
extrai `customer` de `checkout.session.completed`. Qualquer funcionalidade que
precise do cliente no gateway não tem por onde começar.

## Fatores de Decisão

- Custo de construir e manter ecrãs de gestão de meio de pagamento (dados de
  cartão nunca devem tocar a nossa superfície — PCI).
- ADR-0007: o domínio não se acopla a um gateway; a *port* é neutra.
- ADR-0011: a semântica de visibilidade tem um único literal e não se re-audita
  por motivos de apresentação.
- Nem todos os gateways têm autosserviço (Multibanco/MB WAY não têm equivalente).

## Decisão

### D1 — O autosserviço é delegado ao gateway

Redirecionar o prestador para a página de autosserviço do gateway (no caso da
Stripe, o *Customer Portal*), em vez de construir gestão de cancelamento e de
meio de pagamento. Cancelamento, atualização de cartão e histórico de faturas
passam a existir sem ecrãs nossos, e os eventos que daí resultam
(`customer.subscription.updated`, `customer.subscription.deleted`,
`invoice.payment_failed`) entram pelo caminho de webhook já construído e já
obrigatoriamente testado.

Custo aceite: é uma página alojada pelo gateway, com identidade visual dele e
personalização limitada.

### D2 — A capacidade é opcional na *port*, e declarada sem rede

A *port* `PaymentGateway` ganha **duas** operações, deliberadamente separadas:

- `boolean supportsSelfService()` — respondida pelo próprio adaptador, **sem
  chamada de rede**. Alimenta `GET /v1/subscriptions/me`, para que o cliente
  saiba se deve mostrar "Gerir subscrição" sem descobrir qual é o gateway e sem
  pagar uma ida à rede numa leitura quente.
- `Optional<String> createSelfServiceSession(...)` — chamada **apenas** quando o
  prestador carrega no botão. Um gateway sem autosserviço devolve vazio, que o
  *controller* traduz em Problem Details (RFC 9457), nunca em 500.

Rejeitada a alternativa de um `instanceof` sobre uma interface opcional: mantinha
a *port* mínima ao preço de empurrar teste de tipo para todos os chamadores.
Rejeitado também expor o URL como campo de `GET /v1/subscriptions/me`: obrigaria
a criar uma sessão no gateway em cada leitura da subscrição.

### D3 — O cancelamento é sempre no fim do período

A página de autosserviço é configurada para cancelar **no fim do período**
(`cancel_at_period_end`), nunca de imediato. É o que a máquina de estados em
`SubscriptionStatus` já documenta, e é a única configuração compatível com ela:
com cancelamento imediato, a Stripe emite `customer.subscription.deleted` na
hora, `cancel()` marca `CANCELLED`, e um prestador que pagou até dia 12 perde
visibilidade a dia 3.

**Esta é configuração remota, num *dashboard*, invisível em revisão de código.**
Tem de ser verificada pelo teste de ciclo de vida (ADR-0014), não assumida.

### D4 — A não-renovação é um facto de apresentação, não um estado

Entre "o prestador cancelou" e o fim do período, a subscrição continua
`ACTIVE` — está paga e concede visibilidade. Para que o produto reconheça o
cancelamento, `Subscription` ganha um campo `cancelAtPeriodEnd`, alimentado pelo
tratamento de `customer.subscription.updated` (hoje ignorado como
`Unrecognized`).

**Não** se acrescenta um estado `PENDING_CANCELLATION` ao enum. `GRANTING_STATUSES`
deriva de `SubscriptionStatus.grantsVisibility()`, e essa lista propaga-se a
`matching` e a `search` (ADR-0011 D4): acrescentar um estado obrigaria a
re-auditar um invariante de segurança para resolver um problema de texto no ecrã.
O javadoc de `SubscriptionVisibilitySql` documenta uma auditoria que encontrou
esta regra escrita de três formas diferentes — acrescentar estados ao enum é
exatamente como isso volta a acontecer.

Ver `CONTEXT.md`: **não-renovação** e **cancelamento** passam a ser termos
distintos e não são intermutáveis em identificadores nem em mensagens.

### D5 — `gateway_customer_id` passa a ser preenchido

Extrair `customer` de `checkout.session.completed` (onde já está preenchido) e
passá-lo a `attachGatewayIds`, em vez do `null` atual. Sem isto, D1 não tem por
onde criar a sessão de autosserviço.

## Consequências

**Positivas**

- Cancelamento e atualização de cartão passam a existir sem ecrãs nossos e sem
  que dados de cartão toquem a nossa superfície.
- A recuperação de `PAST_DUE` deixa de depender de intervenção humana.
- A *port* continua neutra em forma, sendo honesta sobre capacidade.
- A semântica de visibilidade fica intacta.

**Negativas / Custos**

- Uma capacidade da *port* que só um adaptador implementa — assimetria real,
  assumida em vez de escondida.
- Duas configurações remotas passam a ser vinculativas (a página de autosserviço
  e o cancelamento no fim do período), e configuração remota falha em silêncio:
  só o teste de ciclo de vida as protege.
- Mais um tipo de evento a tratar (`customer.subscription.updated`).

## Ligações

- Stripe Customer Portal: https://docs.stripe.com/customer-management
- Cancelamento no fim do período: https://docs.stripe.com/billing/subscriptions/cancel
