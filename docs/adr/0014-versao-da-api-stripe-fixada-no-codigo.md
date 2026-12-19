# ADR-0014: Versão da API Stripe fixada no código, com leitura tolerante à forma do payload

- **Estado:** Substituído por ADR-0018
- **Data:** 2026-09-09
- **Decisores:** Equipa ServiMatch
- **Relacionado:** ADR-0007, ADR-0011

## Contexto e Problema

O adaptador `StripePaymentGateway` (ADR-0007) foi escrito sem declarar contra que
versão da API Stripe fala. Na ausência de um cabeçalho `Stripe-Version`, a Stripe
usa a **versão por omissão da conta**, definida implicitamente no primeiro pedido
que a conta faz e configurável no *dashboard*. Essa versão:

- não está escrita em lado nenhum do repositório;
- difere entre a conta de desenvolvimento, a de CI e a de produção, consoante a
  data em que cada uma foi criada;
- muda a **forma dos objetos entregues nos webhooks**, não só a das respostas.

O problema deixou de ser teórico. Na versão `2025-03-31.basil`, a Stripe
**removeu** o campo `subscription` do objeto `Invoice`, substituindo-o por
`parent.subscription_details.subscription`. O adaptador lê `invoice.subscription`
em `invoice.payment_succeeded` e `invoice.payment_failed`.

Consequência numa conta criada depois dessa versão, **não detetável pelos testes
atuais** (que usam um *stub* HTTP local a devolver a forma antiga):

1. O primeiro pagamento funciona — `checkout.session.completed` traz
   `client_reference_id` com o nosso `subscriptionId`.
2. A **renovação** traz apenas `invoice.payment_succeeded`. Sem `subscription` e
   sem `client_reference_id`, `WebhookIngestService.resolveSubscriptionId`
   devolve `null` e o evento fica `IGNORED`.
3. A reconciliação **não recupera**: só reprocessa eventos `RECEIVED`/`FAILED`.
4. `SubscriptionPeriodEndJob` expira a subscrição; `reconcileAgainstGateway` só
   percorre `PENDING`/`ACTIVE`/`PAST_DUE`, pelo que nunca mais lhe toca.

Resultado: **um prestador que continua a ser cobrado pela Stripe perde
visibilidade de forma permanente e silenciosa.** É exatamente o modo de falha que
o CLAUDE.md §5 descreve — verde durante meses e desligado.

## Fatores de Decisão

- Determinismo: a mesma versão em desenvolvimento, CI e produção.
- Visibilidade: a versão tem de ser legível no repositório, não no *dashboard*.
- Custo de acompanhar as *breaking changes* futuras da Stripe.
- Robustez perante contas com omissões diferentes (a fixação do endpoint de
  webhook é configuração remota, e configuração remota falha).

## Opções Consideradas

1. **Fixar numa versão pré-Basil** (ex.: `2020-08-27`) — o código atual passa a
   estar correto sem alterações.
2. **Adotar a versão corrente e ler só `parent.…`** — sem ramo morto, mas quebra
   se apontado a uma conta fixada numa versão antiga.
3. **Não fixar; corrigir apenas a leitura para a forma nova** — mantém a
   reconfiguração silenciosa possível.
4. **Fixar explicitamente e ler as duas formas.**

## Decisão

**Opção 4.**

- O adaptador envia `Stripe-Version` em **todos** os pedidos de saída. A versão é
  uma constante do código, não uma variável de ambiente: é parte do contrato que
  o *parsing* implementa, e não deve ser alterável sem alterar o código que a
  acompanha.
- O *endpoint* de webhook na Stripe é configurado com a **mesma** versão.
- A leitura do identificador de subscrição em objetos `Invoice` tenta
  `parent.subscription_details.subscription` e, em falha, o legado
  `subscription`. O mesmo princípio aplica-se a qualquer campo que a Stripe venha
  a mover.

A fixação da versão é a decisão; a leitura tolerante é a rede de segurança para
quando a fixação não estiver em vigor (conta mal configurada, *endpoint* criado à
mão, ambiente novo). Não substitui a fixação.

## Consequências

**Positivas**

- A versão da API passa a ser um facto do repositório, revisável em *code review*.
- O adaptador fica correto em contas criadas antes e depois de Basil.
- A atualização de versão passa a ser uma alteração de código deliberada,
  acompanhada dos testes que a exercitam.

**Negativas / Custos**

- Um ramo de leitura duplicado por cada campo movido — dívida pequena mas real,
  a remover quando todas as contas estiverem comprovadamente fixadas.
- Obriga a acompanhar o *changelog* da Stripe para decidir quando subir a versão;
  a subida deixa de ser automática.

## Notas de implementação (não vinculativas)

O defeito da reconciliação descrito no contexto é **independente** desta decisão e
não é resolvido por ela: `reconcileOne` usa `latestGatewayPaymentId`, que após o
primeiro ciclo é o id da *Checkout Session*. Uma sessão concluída lê-se `paid`
para sempre — é um objeto histórico congelado, não o estado corrente da
subscrição. A reconciliação deve usar o `gateway_subscription_id` quando existe.
Tratado em ADR próprio ou como correção de defeito, conforme o âmbito.

## Ligações

- Stripe — remoção de `invoice.subscription` em Basil: https://docs.stripe.com/changelog/basil/2025-03-31/adds-new-parent-field-to-invoicing-objects
- Stripe — versionamento de webhooks: https://docs.stripe.com/webhooks/versioning
- Stripe — atualizações de versão: https://docs.stripe.com/upgrades
