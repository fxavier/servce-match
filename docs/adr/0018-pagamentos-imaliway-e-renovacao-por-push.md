# ADR-0018: Pagamentos iMaliWay e renovação por push

- **Estado:** Aceite
- **Data:** 2026-12-19
- **Decisores:** humano (dono do produto), `arquiteto`
- **Relacionado:** ADR-0007 (substituído), ADR-0011 (D4 emendado), ADR-0014
  (substituído), ADR-0015 (D1, D2, D3 e D5 substituídos; D4 mantém-se), ADR-0016
  (mantém-se, com exceção temporária), ADR-0017, ADR-0019
- **Decisões do ledger registadas:** D3, D4 (corrigido por D14), D5, D8, D12, D13,
  D14, D15, D16, D17, D22 (run `mozambique-market`); D27–D31 na
  [adenda de 2026-12-20](#adenda--2026-12-20-d27d31); D29 emendado, H2, H1/M1/M2 e redação de
  D3 corrigida na [adenda 2](#adenda-2--2026-12-20-revisão-g6-d29-emendado-h2-d3)

## Contexto e Problema

Com Moçambique como único mercado (ADR-0017), os gateways do ADR-0007 — Stripe
(cartão), Eupago/IfthenPay (MB WAY, Multibanco) e PayPal — deixam de servir. Em
Moçambique paga-se sobretudo por **carteira móvel** (M-Pesa, e-Mola, mKesh) e o
cartão é minoritário.

O dono do produto escolheu o **iMaliWay** (Paytek) como gateway. Da documentação
pública (https://imaliway.co.mz/doc2/doc.html, lida em 2026-12-19):

- `POST /payments` com `payment_type=push` envia um pedido de pagamento **USSD**
  ao número do pagador; a documentação lista `payment_method` ∈ `mpesa`, `emola`,
  `mkesh`, `imali` (este último excluído por D3 — ver perguntas em aberto).
- `partner_transaction_id` é **nosso**, com exatamente 12 caracteres
  alfanuméricos; reutilizá-lo devolve `406`.
- `GET /payments/status` devolve `PENDING`, `SUCCESS`, `FAILED` ou `EXPIRED`.
- Webhooks assinados com **HMAC-SHA256** sobre `timestamp + "." + corpo em bruto`
  (cabeçalhos `X-Webhook-Id`, `X-Webhook-Timestamp`, `X-Webhook-Signature`);
  a documentação manda rejeitar *timestamps* com mais de 5 minutos; reentrega até
  10 tentativas em 72 h.
- `expiration_datetime` do push é **opcional, com omissão de 2 minutos**; o máximo
  aceite não está documentado.
- `amount` é decimal em meticais, **mínimo 10 MT**.
- Recorrência só existe como variante de *Pay-By-Link* (`type=RECURRING`), sem
  descrição de como cada ciclo é cobrado. Reembolsos não são documentados.

Não há débito automático documentado sobre carteira móvel. A renovação mensal tem
por isso de ser **conduzida por nós**: no fim de cada período, pedimos o pagamento
e o prestador aprova-o no telemóvel. Isto muda o ciclo de vida da subscrição, a
semântica de `PAST_DUE` e, por consequência, o literal de visibilidade do
ADR-0011.

O código atual tem ainda um defeito que esta mudança torna visível:
`WebhookIngestService` (linha 188 em `feat/arquiteto/mozambique-market`) passa uma
subscrição `PENDING` a `PAST_DUE` quando o **primeiro** pagamento falha. Com push,
uma primeira tentativa falhada (prestador não viu o USSD) é o caso normal e não pode
gerar estado de dívida.

## Fatores de Decisão

- **Só comportamento documentado** do gateway; o que está por confirmar não pode
  ser pilar do desenho.
- **O estado da subscrição tem um dono** (`billing`, ADR-0011 D3) e a regra de
  visibilidade **um literal** (ADR-0011 D4, CLAUDE.md §4).
- **Falha fechada**: nenhum atraso de *job* pode prolongar visibilidade sem limite.
- **Nunca cobrar mais do que foi aceite** pelo prestador.
- **Um push vivo por ciclo**: dois USSD seguidos para o mesmo mês são cobrança
  duplicada à espera de acontecer.
- Requisitos de webhook do CLAUDE.md §4 (assinatura, idempotência por
  `raw_event_id`, reconciliação) **não se negociam**.

## Opções Consideradas

### Gateway

1. **iMaliWay** (agregador: M-Pesa, e-Mola e mKesh num só contrato).
2. **Integração direta por operador** (API M-Pesa da Vodacom, e-Mola, mKesh).
3. **Gateway internacional de cartão** como único meio.

### Renovação

1. **Recorrência do gateway** (*Pay-By-Link* `RECURRING`).
2. **Push por ciclo conduzido por nós**, com período de graça.
3. **Renovação manual**: o prestador volta à app e paga quando quiser.

### Forma da fronteira `billing` ↔ `payments` (design-it-twice, nó A3)

1. **Interface mínima** — *port* de 3 métodos, `ChargeStatus` único.
2. **Flexibilidade máxima** — *capabilities*, 7 desfechos, instrumentos e
   finalidades tipados.
3. **Caller comum trivial** — módulo profundo `SubscriptionCharging.charge` sobre a
   *port* atual de 6 métodos.
4. **Híbrido 3 + 1** — o módulo profundo do 3 sobre a *port* de 3 métodos do 1.

## Decisão

### D3 — iMaliWay como gateway único, atrás da *port* `PaymentGateway`

- O iMaliWay é o **único** gateway. A *port* `PaymentGateway` mantém-se como a
  abstração, mas é sobretudo uma **costura de teste** (adaptador falso na suíte
  hermética): a cobrança e a reconciliação estão ligadas a `@Qualifier("imaliway")`
  e a V25 removeu a coluna `payment.gateway`. Um segundo gateway **não** entra "sem
  tocar no domínio": exige uma coluna de encaminhamento por pagamento, seleção do
  adaptador por pagamento e um ADR novo. *(Redação corrigida na adenda 2.)*
- Métodos aceites: `MPESA`, `EMOLA`, `MKESH` (mapeados para `mpesa`, `emola`,
  `mkesh` no adaptador). A carteira `imali` fica **excluída** até a Paytek
  esclarecer o seu endereçamento: a conta iMali é um número de conta de 9 dígitos,
  não um MSISDN, e o número pagador só é validado como MSISDN. Não se adivinha o
  formato; a inclusão futura é aditiva (novo valor de enum) e exige resposta
  escrita da Paytek.
- **Stripe, Eupago, IfthenPay e PayPal saem** no run 2 — remoção, não camada por
  cima: adaptadores, `GatewayFamily`, `GatewayCode`, `ReturnUrlAllowlist`, colunas
  `gateway_*` de `subscription` e respetivos testes.

### D4 + D14 + D15 — Renovação por push, com graça de 3 dias e fim em `CANCELLED`

- No fim do período, `SubscriptionPeriodEndJob` pede a cobrança da renovação
  (**push de renovação**) ao número pagador e a subscrição passa de `ACTIVE` a
  `PAST_DUE`, com `grace_ends_at = fim do período anterior + 3 dias`.
- O prestador é **avisado quando o push é enviado** (D12: por evento de `billing`).
- `SUCCESS` dentro da graça → `ACTIVE`.
- **Fim da graça sem pagamento → `CANCELLED`** (D14). O ledger D4 dizia "expira";
  fica corrigido: o glossário já define o esgotamento de `PAST_DUE` como
  **Cancelamento**, e `EXPIRED` mantém o significado de fim de período **sem
  tentativa** de renovação.
- **Âncora fixa (D15):** o período renovado é `[fim anterior, fim anterior +
  intervalo)`. Pagar no terceiro dia de graça não estende o período: não há deriva
  nem dias gratuitos.
- Com não-renovação declarada (`cancelAtPeriodEnd`, ADR-0015 D4), não há push: no
  fim do período a subscrição passa a `CANCELLED`.
- **A não-renovação passa a ser um endpoint nosso**, em substituição do
  autosserviço Stripe (ADR-0015 D1, D2, D3, D5): o prestador declara e retira a
  não-renovação, e altera o número pagador, por rotas do contrato (trabalho do
  `api-contract`), escritas em `billing`. A *port* perde `supportsSelfService` e
  `createSelfServiceSession`. ADR-0015 D4 (facto, não estado) mantém-se.
- **Falha da primeira cobrança deixa a subscrição em `PENDING`** (corrige
  `WebhookIngestService.java:188`). Só uma subscrição que já teve período pago pode
  estar em `PAST_DUE`.
- A recorrência *Pay-By-Link* `RECURRING` **não é usada**; fica como pergunta à
  Paytek.

### D5 — Número pagador em `billing`

- `payerMsisdn` é um facto de `billing`, ligado à subscrição: indicado no primeiro
  *checkout* e editável pelo prestador.
- Validado **à entrada** em E.164 moçambicano: `+258 8[2-7]XXXXXXX`. O adaptador é
  responsável por converter para o formato local que a API espera.
- O operador é **sugerido** pelo prefixo e **escolhido** pelo prestador (há
  portabilidade de número).
- **Nunca em log**; **mascarado** em todas as respostas da API e em `toString`.
  Eventos publicados por `billing` não o transportam.

### D8 — A renovação cobra o preço acordado

A subscrição guarda o **preço acordado** no *checkout*; cada push de renovação
cobra esse valor, não o preço corrente do plano. A gestão de preços pelo
administrador está no ADR-0019.

### D12 — Fronteira híbrida: módulo profundo sobre uma *port* de três métodos

**`payments.SubscriptionCharging.charge(subscriptionId)`** é o único ponto de
cobrança, partilhado por *checkout* inicial, "pagar agora", *job* de renovação e
reconciliação. Internamente:

1. **Persistir antes de chamar**: em transação, `billing` aceita iniciar a
   cobrança (compare-and-set sobre o estado) e `payments` grava o pagamento com a
   sua referência de 12 caracteres (`partner_transaction_id`) **antes** do pedido
   HTTP.
2. Pedido HTTP **fora de transação**.
3. Atualização condicional do pagamento com o resultado.

Um **índice único parcial** garante no máximo **um push vivo por (subscrição,
ciclo)**. Um `406` (referência repetida) resolve-se consultando `status(ref)`, não
gerando outra.

A **port `PaymentGateway`** passa a ter três métodos:

- `requestCharge(Charge) → ChargeStatus`
- `receive(rawBody, headers) → Inbound` — verificação de assinatura, *timestamp* e
  *parsing* **fundidos**: é impossível, por tipo, obter um estado de um corpo não
  verificado.
- `status(ChargeRef) → ChargeStatus`

`ChargeStatus` é **um único vocabulário** (pendente, sucesso, falha, expirado, não
encontrado, inalcançável) para resposta síncrona, webhook e reconciliação, aplicado
por **um único `ChargeOutcomeApplier`**. A identidade do gateway deixa de ser um
método da *port*.

**`billing` calcula o período** (D15) e aplica-o com **compare-and-set**: confirmar
um pagamento de um ciclo já pago é um no-op. A **notificação** do push enviado sai
de um **evento publicado por `billing`**, sem o número pagador, consumido por
`notifications` — sem dependência de módulo nova.

Nada do design 2 é adotado.

### D13 — Visibilidade durante a graça: o literal único muda, e continua em `billing`

O push USSD pode não ser visto de imediato; a graça existe para não punir minutos
de atraso. Por isso a subscrição em graça **concede visibilidade**. Este ponto
**emenda o ADR-0011 D4** (o que se mantém do ADR-0011: resolução na leitura, um
dono, um literal).

O literal de visibilidade passa a ser:

```
(status ∈ {ACTIVE, PAST_DUE} ∧ current_period_end ≥ now − tolerância)
∨ (status = PAST_DUE ∧ grace_ends_at > now)
```

- Continua a ser **um único literal, publicado só por `billing`**
  (`SubscriptionVisibilitySql` / `SubscriptionLifecycle.isVisibilityEligible`).
  `matching` e `search` consomem o fragmento; ninguém o reescreve.
- `grace_ends_at` é coluna de `billing`, escrita **só** pela transição para
  `PAST_DUE` da renovação e limpa no regresso a `ACTIVE`. Tem escritor
  identificável (ADR-0011 D9).
- **Falha fechada mantida**: o fim da graça é comparado **na leitura**; um
  `GraceExpiryJob` atrasado não prolonga visibilidade. `grace_ends_at` nulo nega
  (subscrição `PENDING` nunca recebe graça — ADR-0011 D5 mantém-se).
- `EXPIRED` e `CANCELLED` nunca concedem visibilidade.

### D16 — `SUCCESS` depois de estado terminal

Um pagamento confirmado para uma subscrição já `CANCELLED`/`EXPIRED` é **registado
e marcado para operações**; **não** reativa a subscrição. O reembolso é manual
(a capacidade de reembolso do iMaliWay não está documentada).

### D17 — TTL do push configurável, omissão 15 minutos

O TTL do push é configuração, com omissão **15 minutos**, enviado explicitamente
em `expiration_datetime`. É **provisório até medição no sandbox**: a documentação
fixa a omissão em 2 minutos mas não diz o máximo aceite. Se o sandbox recusar 15
minutos, o valor desce por configuração, sem ADR novo.

### Webhooks — invariantes que se mantêm

O CLAUDE.md §4 aplica-se sem alteração: verificar assinatura (aqui, HMAC-SHA256
com *timestamp* dentro de 5 minutos) antes de qualquer efeito; idempotência por
`raw_event_id` (`X-Webhook-Id`) com restrição única; job de reconciliação que usa
`status(ref)` para cobranças pendentes; nunca ativar subscrição a partir de evento
não verificado. A leitura do nome do evento tolera as duas grafias que a própria
documentação usa (`PAYMENT.SUCCESS` e `payment.success`) — o princípio de leitura
tolerante do ADR-0014 sobrevive à sua substituição.

### ADR-0016 — capturas do sandbox pendentes

O ADR-0016 continua em vigor. **Exceção temporária e delimitada:** como as
credenciais de sandbox ainda não existem, o adaptador é construído primeiro contra
os **exemplos documentados** em https://imaliway.co.mz/doc2/doc.html. Essas
*fixtures* ficam identificadas como "documentadas, não capturadas" e **não
autorizam ativar o iMaliWay em produção**: a ativação exige substituí-las por
capturas do sandbox e uma execução da suíte viva.

Perguntas em aberto à Paytek (do ledger):

- Base URL: `paytek-africa.net:11901/api/partners/imaliway/v2` (documentação) vs
  `api.imaliway.co.mz/v1` (página inicial).
- Cartões/PayPal anunciados na página inicial e ausentes de `payment_method`.
- Formato do nome do evento: `PAYMENT.SUCCESS` vs `payment.success`.
- `RECURRING` (*Pay-By-Link*): como cobra cada ciclo (re-aprovação ou token)?
- Credenciais de sandbox.
- Acrescentadas aqui: máximo aceite em `expiration_datetime` (D17); existência
  de reembolso por API (D16).
- **Carteira `imali` (excluída por D3 até resposta):** é endereçada pelo MSISDN
  ou pelo número de conta de 9 dígitos? Se pela conta, que campo do pedido a
  transporta e como se valida?

## Racional

**Gateway.** O iMaliWay dá os três operadores num só contrato, com
webhook assinado, consulta de estado e referência nossa única — as três peças que
o *hardening* atual já pressupõe. A integração direta por operador triplicaria
contratos, assinaturas e reconciliação. Cartão como único meio exclui a maioria
dos prestadores.

**Renovação.** A recorrência do gateway não está documentada no ponto que
interessa (como cada ciclo é cobrado) e poria o estado da subscrição a depender
de um mecanismo opaco — o ADR-0014 mostrou o custo disso. A renovação manual
perde prestadores por esquecimento. O push por ciclo usa só comportamento
documentado e mantém o estado num dono.

**Fronteira (híbrido 3 + 1).** O design 3 dá profundidade ao chamador: quatro
pontos de entrada, uma operação. O design 1 impõe a ordem de segurança pelo tipo
(não há estado sem verificação) e um só vocabulário de desfecho, o que elimina o
ramo divergente entre webhook e reconciliação. O design 2 tinha, segundo o seu
próprio autor, 30–40 % de superfície sem adaptador em produção.

**Graça visível (D13).** Esconder o prestador no minuto em que o USSD é enviado
puniria o caso normal (pagamento com alguns minutos ou horas de atraso). Três dias,
comparados na leitura, dão a tolerância sem abrir uma falha aberta.

## Consequências

**Positivas**

- Pagamento pelos meios que o mercado usa, num só contrato.
- O ciclo de vida da subscrição fica inteiramente em `billing`, sem depender de
  recorrência opaca do gateway.
- Um ponto de cobrança e um vocabulário de desfecho: webhook, resposta síncrona e
  reconciliação aplicam o mesmo código.
- Remove três adaptadores e a capacidade de autosserviço assimétrica do ADR-0015.
- Corrige o defeito `PENDING → PAST_DUE` na primeira cobrança.

**Negativas / Custos**

- **Fornecedor único**: indisponibilidade do iMaliWay impede novas subscrições e
  renovações. A *port* torna a troca localizada, não gratuita.
- **Renovação depende de ação do prestador** todos os meses; haverá churn por
  push ignorado que o débito automático evitaria. A graça mitiga, não elimina.
- **O literal de visibilidade fica mais complexo** (dois ramos) e muda um
  invariante de segurança auditado; `matching`, `search` e os testes do ADR-0011
  têm de ser revistos com ele.
- **Visibilidade sem pagamento até 3 dias** por ciclo — custo de receita aceite.
- **Adaptador construído sem capturas**: até haver sandbox, a suíte hermética
  testa a nossa leitura da documentação, que é exatamente o risco descrito no
  ADR-0016. A produção fica bloqueada até à captura.
- **Reembolso manual** (D16) é trabalho operacional sem ferramenta.
- O **número pagador é PII nova** em `billing`, com obrigações de mascaramento,
  retenção e apagamento.
- O TTL (D17) e o formato do evento estão por medir; valores provisórios podem
  mudar depois do sandbox.

## Alternativas rejeitadas

- **Manter Stripe/Eupago/IfthenPay:** não servem o mercado.
- **Integração direta por operador:** três integrações para o valor de uma.
- **Cartão como meio único:** exclui a maioria dos prestadores.
- **Recorrência `RECURRING` do *Pay-By-Link*:** comportamento por ciclo não
  documentado; fica como pergunta, não como pilar.
- **Renovação manual sem push:** perde prestadores por esquecimento.
- **Esconder durante a graça:** pune o caso normal.
- **Fim da graça → `EXPIRED`:** contradiz o glossário (`EXPIRED` = sem tentativa).
- **Âncora no momento do pagamento:** deriva do ciclo e oferece dias de graça.
- **Reativar automaticamente após `SUCCESS` tardio:** um estado terminal deixaria
  de ser terminal.
- **Design 2 (*capabilities*):** superfície morta em produção.

## Adenda — 2026-12-20 (D27–D31)

Decisões tomadas durante a implementação e a revisão do run `mozambique-market`
(planos 004b, 009 e 010). **Refinam** este ADR sem o contradizer: nenhuma decisão
acima é revogada, pelo que se registam aqui como adenda e não num ADR novo. O texto
original fica como estava; onde esta adenda o precisa, di-lo explicitamente.

### D27 — Não-renovação declarada durante a graça

Se o prestador declara a não-renovação (`cancelAtPeriodEnd`) **com a subscrição já
em `PAST_DUE`**, o `NonRenewalPeriodEndJob` passa-a a `CANCELLED` na sua próxima
execução: o período já terminou, e quem declarou não renovar não fica em graça. O
*job* trata `ACTIVE` e `PAST_DUE` com `cancel_at_period_end` e período terminado
da mesma forma.

**Caso aceite:** o push de renovação já tinha sido enviado quando a não-renovação foi
declarada e ainda pode estar **vivo** (até ao TTL). Se o prestador o aprovar depois
do cancelamento, o pagamento chega a uma subscrição terminal e aplica-se D16:
registado, marcado para operações (`PAID_AFTER_TERMINAL` no log, com
`requires_manual_review`), sem reativação, reembolso manual. Não se tenta anular o
push no gateway: a anulação não está documentada no iMaliWay.

### D28 — Tolerância de pagamento tardio

- Um pagamento de renovação é **aceite** se `paidAt < grace_ends_at +
  LATE_PAYMENT_TOLERANCE`. A tolerância é igual ao TTL do push (D17, 15 min) e é
  **uma constante única** em `billing` (`BillingCalendar.LATE_PAYMENT_TOLERANCE`);
  `payments` deriva dela a omissão **e o teto** do TTL configurado (um TTL acima da
  tolerância é limitado a ela e registado). Assim, um push enviado ainda dentro da
  graça pode sempre concluir.
- **`paidAt = min(instante observado, expires_at do push)`**. Parte-se do princípio
  de que o gateway impõe o `expiration_datetime` que enviámos (não documentado;
  marcado `TODO_PAYTEK` no código): um pagamento observado tarde (webhook atrasado,
  reconciliação) não pode ter ocorrido depois da expiração do push. Sem isto, o
  desfecho dependeria do atraso de entrega do webhook.
- Pagamento com `paidAt` fora da janela → tratado como pós-terminal (D16).
- **A visibilidade não muda**: continua a terminar em `grace_ends_at` (D13). A
  tolerância alarga a janela em que o dinheiro é **aceite**, não a janela em que o
  prestador é **visível**.

### D29 — `EXPIRED` passa a ser só legado

> **Emendado pela [adenda 2](#adenda-2--2026-12-20-revisão-g6-d29-emendado-h2-d3):**
> `EXPIRED` é **removido** do contrato, do enum e dos clientes neste mesmo PR. O
> primeiro ponto abaixo ("mantém-se no enum e no contrato") deixa de valer; os
> restantes mantêm-se.

- `SubscriptionStatus.EXPIRED` **mantém-se** no enum e no contrato (regra aditiva,
  ADR-0008: um valor publicado não se remove), mas **nenhum caminho de produção o
  escreve**. Lê-se como terminal e nunca concede visibilidade. O fim de período sem
  pagamento é `CANCELLED` (D14), com ou sem não-renovação.
- Isto **corrige** a frase de D4 + D14 "`EXPIRED` mantém o significado de fim de
  período **sem tentativa** de renovação": na renovação por push não há fim sem
  tentativa (sem número pagador não há subscrição paga), pelo que o estado deixou de
  ter escritor.
- O evento `SubscriptionExpired` e o seu *listener* foram **removidos**: um evento
  sem publicador é estado morto que um consumidor podia ler como facto.
- Os testes chegam a estados terminais pelo caminho de produção
  (`NonRenewalPeriodEndJob`, `GraceExpiryJob`), não por `INSERT` de `EXPIRED`
  (ADR-0011 D9).

### D30 — Margem de cancelamento

- O `GraceExpiryJob` só passa `PAST_DUE → CANCELLED` depois de
  `grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN`, com
  `CANCEL_MARGIN = 30 min` (constante única em `BillingCalendar`).
- **Motivo:** o *job* de reconciliação corre no mesmo ciclo (10 min, ordem
  indefinida). Sem margem, um webhook perdido de um push aceite dentro da janela
  podia ser recuperado pela reconciliação **depois** do cancelamento — pagador
  cobrado e subscrição cancelada.
- Uma **verificação de arranque** em `payments` (`ReconciliationCadenceCheck`) falha
  o arranque se `período do cron de reconciliação + EXPIRY_SLACK ≥ CANCEL_MARGIN`.
  O cron é sobreponível por ambiente
  (`SERVIMATCH_PAYMENTS_RECONCILIATION_CRON`); a margem não pode deixar de cobrir a
  cadência por descuido de configuração.
- A janela de aceitação (D28) e a visibilidade (D13) **não mudam**: a margem só
  atrasa a consolidação do estado terminal.
- **Consequência para clientes:** entre `grace_ends_at` e o cancelamento, a
  subscrição continua a ser devolvida como `PAST_DUE` com um `graceEndsAt` já
  passado. Web e mobile têm de tratar **`graceEndsAt` no passado como graça
  terminada** (não mostrar "em graça", não oferecer o prestador como visível). O
  contrato (`api-contract`) documenta esta leitura no campo.

### Pagamento duplicado do mesmo ciclo

O índice único parcial de D12 garante um push **vivo** por ciclo, mas não impede dois
pagamentos `SUCCEEDED` para o mesmo ciclo (por exemplo, um push expirado aprovado
tarde e um "pagar agora" posterior). Depois de gravar um sucesso, se o ciclo tiver
mais de um `SUCCEEDED`, **todos** são marcados para operações num único `UPDATE`
(`DUPLICATE_PAYMENT` no log), para que operações veja sempre o par e decida o
reembolso. O domínio aplica o ciclo uma vez (compare-and-set, D12); o duplicado
nunca estende o período.

### D31 — Inteiros JSON rejeitam qualquer parte fracionária

Os campos inteiros da API (`amountCents`, limites, `rankingBoost`, …) **rejeitam**
qualquer literal numérico com parte fracionária, **incluindo `1000.0`** → `400`
Problem Details. Falha fechada: todos os clientes publicados enviam literais
inteiros, e aceitar `1000.0` abriria a porta a `1000.5` arredondado em silêncio.

**Custo declarado:** diverge do modelo de dados do JSON Schema, que não distingue
inteiros de outros números (2020-12 core §4.2.1) e onde `1000.0` é um `integer`
válido. Um cliente gerado ou um validador de esquema pode considerar válido um corpo
que o servidor recusa. O `api-contract` acrescenta a nota à descrição de
`amountCents` (e dos restantes inteiros de escrita); alargar para aceitar `1000.0`
mais tarde é aditivo, o inverso não seria.

### Consequências negativas desta adenda

- **Até ~55 min de `PAST_DUE` "fantasma"** por ciclo não pago (`grace_ends_at` +
  tolerância 15 min + margem 30 min + até 10 min da cadência do `GraceExpiryJob`)
  em que a API devolve um estado não terminal; a correção depende de cada cliente
  aplicar a regra de D30. A visibilidade não é afetada.
- **D27 aceita cobrar quem já cancelou** quando o push vivo é aprovado — mitigado
  só por reembolso manual (D16).
- **D28 depende de um comportamento não documentado** (o gateway respeitar
  `expiration_datetime`); se o sandbox o desmentir, a regra de `paidAt` tem de ser
  revista num ADR novo.
- ~~**`EXPIRED` fica como valor publicado sem escritor**~~ — deixou de se aplicar:
  `EXPIRED` foi removido (adenda 2).
- **Mais duas constantes acopladas** (`CANCEL_MARGIN`, `EXPIRY_SLACK`) ao cron de
  reconciliação; a verificação de arranque troca um defeito silencioso por uma
  falha de arranque.

## Adenda 2 — 2026-12-20 (revisão G6): D29 emendado, H2, D3

Decisões do dono do run sobre a revisão de arquitetura G6 (itens H1–H3 e F1–F5).
O ADR ainda não entrou no `main`; regista-se como adenda para manter o rasto.

### D29 emendado — `EXPIRED` removido, não mantido como legado

- `SubscriptionStatus.EXPIRED` é **removido** do enum, do contrato
  (`docs/api/openapi.yaml`) e dos clientes web e mobile **neste PR**. Não fica como
  valor legado.
- **Porque é legítimo agora:** a quebra única do ADR-0017 D1 ainda não entrou no
  `main` e não existe cliente publicado. Retirar o valor dentro dessa mesma quebra
  não é uma segunda quebra; depois de o PR entrar, a regra aditiva do ADR-0008 volta
  a valer sem exceção e um valor removido não volta.
- Os estados terminais da subscrição passam a ser **só `CANCELLED`**. O estado do
  push (`ChargeStatus` expirado) é outro vocabulário e não é afetado.
- O resto de D29 mantém-se: nenhum evento `SubscriptionExpired`, testes chegam a
  `CANCELLED` pelo caminho de produção.

### H2 — Preço acordado obrigatório

- O *fallback* legado de `billing` que, sem `agreed_*`, cobrava o preço corrente do
  plano é **apagado**, com o teste que fabricava esse estado (ADR-0011 D9: era o
  único escritor do caso). A V25 torna `agreed_amount_cents`/`agreed_currency`
  **`NOT NULL`**, depois do *backfill* a partir do plano.
- **Efeito:** D8 deixa de poder ser desfeito em silêncio. Uma subscrição sem preço
  acordado já não é estado representável; uma alteração de preço pelo administrador
  (ADR-0019) nunca chega a uma subscrição existente por omissão.
- **Custo:** a V25 falha se o *backfill* deixar alguma linha por preencher; não há
  dados de produção, por isso o risco é só de bases de desenvolvimento antigas
  (`down -v`, já exigido pela V24/V902). A alteração à V25 é do `db-migrations`; a
  remoção do *fallback* e do teste é do `backend-payments`.

### D3 — Redação corrigida

A frase "um segundo gateway entra como adaptador novo, sem tocar no domínio"
sobrevendia a *port*: ver o texto corrigido em D3. Não há decisão nova; o custo
"fornecedor único" das Consequências fica mais exato — trocar de gateway é
localizado, acrescentar um segundo exige ADR.

### Endurecimento da auditoria A8 (H1, M1, M2)

- **H1 — Guarda contra troca de preço.** Enquanto existir push vivo, mudar plano ou
  pagador responde `409`; em defesa em profundidade, a ativação e a renovação fazem
  CAS sobre `agreed_amount_cents` igual ao montante pago. Divergência não aplica
  nada, devolve `AMOUNT_MISMATCH` e marca o pagamento para reembolso manual (D16).
- **M1 — Limite de pushes por subscrição:** 3 por hora, 6 por dia e pausa de 10
  minutos depois de um push falhado, contada desde a criação do push falhado (a
  recusa do pagador é síncrona e a tabela `payment` não tem coluna de hora de
  falha, por isso `created_at` é, na prática, a hora da falha). Tudo contado na
  tabela `payment`; excedido,
  responde `409` com `Retry-After` (o contrato não tem `429` nestes *endpoints*).
  Aplica-se também aos pushes de renovação.
- **M2 — Webhooks em quarentena guardam só o SHA-256 e o tamanho do corpo**, nunca o
  corpo (pode conter PII). *Seguimento em aberto:* não há ainda *job* de retenção
  para os eventos de webhook guardados.

### Questões em aberto / gatilhos de reavaliação

- **F1 — "Plano em vigor" publicado por `billing`.** `providers` reescreve o
  conjunto `ACTIVE ∨ PAST_DUE` em `limitsFor` (ADR-0019 D32) e no `premiumBadge`. É
  a mesma classe de defeito que o literal único de visibilidade evita. *Gatilho:*
  qualquer mudança ao conjunto de estados que conferem plano → `billing` publica uma
  consulta única de "plano em vigor" e `providers` passa a consumi-la.
- **F3 — Cancelamento da graça acoplado por tempo à reconciliação.** D30 resolve
  com uma margem e uma verificação de arranque; continua a ser um acoplamento
  temporal entre dois *jobs*. Alternativa por estado: o `GraceExpiryJob` não cancela
  enquanto houver push do ciclo em estado não final ou não reconciliado. *Gatilho:*
  qualquer alteração à cadência da reconciliação, ao TTL (D17) ou um incidente de
  "pago e cancelado" → run de arquitetura dirigido e ADR novo.
- **F5 — Sem superfície operacional para `requires_manual_review`.** D16, D27 e o
  pagamento duplicado marcam linhas para operações, mas não há consulta, *endpoint*
  de administração nem alerta que as mostre; hoje só o log. *Gatilho:* **antes de
  ativar o iMaliWay em produção** (já bloqueada pelo ADR-0016) tem de existir pelo
  menos um alerta ou listagem administrativa.

**Custo declarado desta adenda:** remover `EXPIRED` obriga web e mobile a
regenerar/ajustar no mesmo PR; uma subscrição `EXPIRED` numa base de
desenvolvimento antiga deixa de ser legível (`down -v`).

## Ligações

- iMaliWay — documentação da API (push, estado, webhooks, *Pay-By-Link*), lida em
  2026-12-19: https://imaliway.co.mz/doc2/doc.html
- RFC 2104 (HMAC): https://www.rfc-editor.org/rfc/rfc2104
- ITU-T E.164: https://www.itu.int/rec/T-REC-E.164
- JSON Schema 2020-12 core, §4.2.1 (o modelo de dados não distingue inteiros de
  outros números) e §6.3 (inteiros "SHOULD NOT" ter parte fracionária), lido em
  2026-12-20: https://json-schema.org/draft/2020-12/json-schema-core
- Estudo A3 (design-it-twice, três desenhos comparados): artefacto de trabalho do
  run `mozambique-market`, não versionado; as conclusões vinculativas estão neste
  ADR.
