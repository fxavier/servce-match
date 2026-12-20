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
  D3 corrigida na [adenda 2](#adenda-2--2026-12-20-revisão-g6-d29-emendado-h2-d3);
  D34 (resolve F3) e D35 na [adenda 3](#adenda-3--2026-12-20-f3-e-g5-d34-d35)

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
- **F3 — Cancelamento da graça acoplado por tempo à reconciliação.** *(Resolvida
  pela [adenda 3](#adenda-3--2026-12-20-f3-e-g5-d34-d35), D34: guarda por estado à
  frente da margem.)* D30 resolve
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

## Adenda 3 — 2026-12-20 (F3 e G5): D34, D35

Decisões do `arquiteto` sobre as issues #21 (F3 da revisão G6) e #40 (revisão G5 da
#20). **Refinam** D28 e D30 sem os revogar: a tolerância, a margem e a verificação de
arranque mantêm-se, e nenhuma janela de visibilidade (D13) ou de aceitação (D28)
muda. Por isso ficam como adenda e não como ADR novo, apesar de o gatilho de F3
(adenda 2) apontar para um ADR novo: esse gatilho previa *substituir* o mecanismo
temporal; aqui acrescenta-se uma guarda por estado **à frente** dele e o mecanismo
temporal continua em vigor como segunda linha.

### D34 — Cancelamento da graça guardado pelo estado das cobranças (resolve F3)

**Problema.** O `GraceExpiryJob` (em `billing`) passa `PAST_DUE → CANCELLED` só por
tempo (D30). O que impede cancelar uma subscrição cujo pagamento a reconciliação
ainda vai recuperar é a cadência da reconciliação caber em `CANCEL_MARGIN`; uma
reconciliação atrasada (job parado, gateway em baixo) permite "pago e cancelado". O
estado das cobranças vive em `payments`, que `billing` não pode ler: `billing → {}` e
`payments → {billing, providers, users}` (ver os `package-info.java` de ambos).

**Opções consideradas**

1. **Porta em `billing`, implementada por `payments`** (inversão de dependência):
   `billing` declara a interface no seu pacote de topo; `payments` fornece o único
   *bean*; o `GraceExpiryJob` consulta-a antes de cancelar.
2. **Veto por evento**: `billing` publica "graça a esgotar" e `payments` veta.
3. **Mover a decisão terminal para `payments`**: um *job* em `payments` chama um
   método novo de `SubscriptionLifecycle` que cancela.
4. **`billing` lê `payment` por SQL** (fragmento publicado por `payments`).

**Decisão: opção 1.** Nenhuma dependência de módulo nova, nenhuma interface nomeada
nova.

**A porta** (pacote de topo de `billing`, exposto por omissão; escrita pelo
`backend-payments`):

```java
package pt.servimatch.modules.billing;

public interface UnsettledChargeQuery {
    /**
     * Subconjunto de subscriptionIds com pelo menos uma cobrança por resolver em
     * now (ADR-0018 D34). Coleção vazia → conjunto vazio, sem consulta.
     * Erro → exceção; nunca um conjunto vazio (seria falha aberta).
     */
    Set<UUID> subscriptionsWithUnsettledCharge(Collection<UUID> subscriptionIds, Instant now);
}
```

- **Única implementação:** em `payments.internal` (por exemplo
  `JdbcUnsettledChargeQuery`, `@Component`). `billing` **não** tem implementação por
  omissão: nada de `@ConditionalOnMissingBean`, `Optional<>`, `ObjectProvider` ou
  *stub* "sem cobranças" em código de produção. Sem o *bean*, o arranque falha.
- **Precedente:** `SubscriptionLifecycle.createPending(…, Predicate<UUID> hasLivePush)`
  já recebe de `payments` o facto "push vivo", na mesma direção. D34 generaliza-o
  para um chamador agendado, onde não há `payments` na pilha para passar o facto.

**"Cobrança por resolver" — definição exata.** A subscrição `S` tem cobrança por
resolver no instante `now` se e só se existe uma linha `p` em `payment` com
`p.subscription_id = S` e pelo menos uma de:

- **(a) push vivo:** `p.status IN ('SUBMITTING', 'PENDING')` — de **qualquer** ciclo
  e com `expires_at` passado ou não. Em `PAST_DUE` não há push vivo legítimo de outro
  ciclo; se houver, é anomalia e retém (falha fechada).
- **(b) evento verificado por aplicar:** existe `e` em `payment_gateway_event` com
  `e.transaction_id = p.transaction_id`, `e.signature_verified = true`,
  `e.processing_status IN ('RECEIVED', 'FAILED')` e
  `e.received_at > now − ReconciliationJob.RETRY_WINDOW` — **seja qual for**
  `p.status`. Cobre o push já fechado como `EXPIRED`/`FAILED` cujo `SUCCESS` chegou e
  ficou por aplicar (`markSucceeded` aceita essas origens e D28 ainda o pode aceitar).

**Não** é cobrança por resolver: `p.status = 'SUCCEEDED'` (o `ChargeOutcomeApplier`
chama `confirmPayment` **antes** de gravar `SUCCEEDED`, pelo que um sucesso gravado
já foi visto por `billing`; um `AMOUNT_MISMATCH` fica `PAST_DUE` e cancela, como H1
manda); `FAILED`/`EXPIRED` sem evento por aplicar; eventos `PROCESSED`/`IGNORED`;
quarentena (`signature_verified = false`); eventos fora de `RETRY_WINDOW`.

**Princípio:** a guarda retém o cancelamento **exatamente enquanto a reconciliação
ainda tem trabalho que pode mudar o desfecho do ciclo**. (a) é o conjunto de
`findLiveOlderThan`/`findExpiredLive`; (b) é o de `findStaleUnprocessed`, sem o
limite inferior `LIVE_AFTER` (um evento acabado de chegar também retém). A janela de
(b) **reutiliza** a constante `ReconciliationJob.RETRY_WINDOW`; não se cria um
segundo literal. Colunas e índices já existem (`idx_payment_subscription_id`,
`idx_payment_gateway_event_transaction_id`, ambos `CHAR(12)`): sem migração.

**Algoritmo do `GraceExpiryJob`** (continua em `billing`, mesma cadência):

1. `now = clock.instant()`.
2. **Candidatas:** `SELECT id, provider_id, grace_ends_at FROM subscription WHERE
   status = 'PAST_DUE' AND grace_ends_at + (LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN) <
   now` — o predicado temporal de D30, inalterado. Sem `LIMIT`, como hoje.
3. **Forçadas:** candidatas com `grace_ends_at + LATE_PAYMENT_TOLERANCE +
   CANCEL_HOLD_LIMIT < now`. As restantes são **guardadas**.
4. **Retidas:** `H = UnsettledChargeQuery.subscriptionsWithUnsettledCharge(ids de
   todas as candidatas, now)`. Se a porta lançar, `H = todas as candidatas`, regista
   `ERROR` (`GRACE_CANCEL_GUARD_UNAVAILABLE`, sem PII) e segue para o passo 5.
5. **A cancelar:** `forçadas ∪ (guardadas − H)`, com o *compare-and-set*
   `UPDATE subscription SET status = 'CANCELLED', grace_ends_at = NULL WHERE id IN
   (:ids) AND status = 'PAST_DUE' AND grace_ends_at + (LATE_PAYMENT_TOLERANCE +
   CANCEL_MARGIN) < :now RETURNING id, provider_id`, e publica `SubscriptionCancelled`
   por cada linha devolvida. Conjunto vazio → nenhum `UPDATE`.
6. **Registo:** `INFO` com a contagem de retidas; `WARN` `GRACE_CANCEL_FORCED` (com
   `subscriptionId` e `correlation_id`, sem PII) por cada forçada que estava em `H`.

**Transações.** O passo 4 corre **fora** da transação do cancelamento: no Postgres,
uma exceção SQL aborta a transação em curso e o passo 5 deixaria de poder correr. O
passo 5 e a publicação dos eventos correm **numa só** transação (os
`@ApplicationModuleListener` só recebem eventos publicados dentro de uma). O
`@Transactional` atual sobre `run()` passa a cobrir só o passo 5 (por exemplo,
`TransactionTemplate`).

**Corridas.** O `ChargeOutcomeApplier` aplica `confirmPayment` (CAS sobre a
subscrição) e **só depois** grava o pagamento como `SUCCEEDED`. Logo: se a guarda vê o
push vivo, retém; se o vê `SUCCEEDED`, a subscrição já saiu de `PAST_DUE` e o CAS do
passo 5 não a toca (o Postgres reavalia o `WHERE` sobre a linha confirmada). Durante a
retenção não se abre push novo: a janela de cobrança fechou em `grace_ends_at` (D35).
Um `SUCCESS` que chega **depois** do cancelamento, para um pagamento que a guarda já
via como final e sem evento por aplicar, continua a ser D16 — como antes.

**Limite da retenção.** Nada pode manter `PAST_DUE` para sempre:

- um push de renovação só se abre com `now < grace_ends_at` (D35) e com TTL ≤
  `LATE_PAYMENT_TOLERANCE` (D28), logo `expires_at ≤ grace_ends_at + tolerância`;
- a reconciliação fecha-o como `EXPIRED` depois de `expires_at + EXPIRY_SLACK` assim
  que o gateway responda `Pending`/`NotFound`, ou aplica o desfecho conclusivo; só
  `Unreachable` o mantém vivo, e é marcado `STUCK_LIVE_PUSH` para operações depois de
  `expires_at + STUCK_AFTER_EXPIRY` (1 h);
- um evento por aplicar deixa de reter ao sair de `RETRY_WINDOW` (1 dia);
- **teto absoluto:** `CANCEL_HOLD_LIMIT = 24 h`, **constante única em
  `BillingCalendar`**, contada a partir de `grace_ends_at + LATE_PAYMENT_TOLERANCE`.
  Passado o teto, cancela-se mesmo com cobrança por resolver (passo 3). O push que
  ficou vivo continua a ser reconciliado em `payments`; se vier a ser pago, é
  `PAID_AFTER_TERMINAL` (D16).

Em operação normal o cancelamento ocorre, no pior caso, em `grace_ends_at + 45 min +
cadência`, como em D30. Em degradação, no máximo em `grace_ends_at + 15 min + 24 h +
cadência do GraceExpiryJob`.

**Porque 24 h.** (i) Excede por uma ordem de grandeza `STUCK_AFTER_EXPIRY +
EXPIRY_SLACK` (65 min): quando o teto chega, o push preso já está marcado. (ii) Cobre
um dia de indisponibilidade do gateway — o incidente realista em que a reconciliação
não obtém resposta. (iii) A retenção tem custo para o prestador: sem "pagar agora"
(janela fechada, D35) e sem novo *checkout* (`createPending` devolve a `PAST_DUE`
intacta), fica bloqueado; um dia é o custo aceite. Relação verificada por teste:
`STUCK_AFTER_EXPIRY + EXPIRY_SLACK < CANCEL_HOLD_LIMIT`.

**`CANCEL_MARGIN` e `ReconciliationCadenceCheck` mantêm-se**, sem alteração, como
**segunda linha**: a guarda por estado passa a ser a barreira principal, e a margem
preserva a garantia anterior se a implementação da porta tiver um defeito (por
exemplo, um conjunto de estados errado). A verificação de arranque mantém a cadência
da reconciliação apertada, que agora determina quanto dura a retenção em operação
normal. Retirar qualquer dos dois exige decisão registada.

**Âmbito.** Só o `GraceExpiryJob`. O `NonRenewalPeriodEndJob` não consulta a porta:
o caso de D27 (push vivo aprovado depois da não-renovação) continua aceite e cai em
D16.

**Fronteira Modulith — o que muda nos `package-info.java`** (`backend-platform`):

- `billing`: `allowedDependencies = {}` **inalterado**. Só Javadoc: registar
  `UnsettledChargeQuery` como a "inversão por interface" que o próprio ficheiro já
  previa, com implementação única em `payments` e sem implementação por omissão.
- `payments`: `allowedDependencies = {"modules.billing", "modules.providers",
  "modules.users"}` **inalterado**. Só Javadoc: acrescentar `UnsettledChargeQuery` à
  lista de tipos do pacote de topo de `billing` que usa (aqui, implementa).
- Sem interface nomeada nova: a porta vive no pacote de topo de `billing`, que
  `"modules.billing"` já autoriza. `billing` referencia só um tipo seu; a
  implementação referencia `billing` (direção já permitida). Não há ciclo.
  `ApplicationModules.verify()` tem de passar sem alargar nada; se falhar, é defeito
  de implementação, não motivo para alargar.

**Opções rejeitadas.**

- **2 (veto por evento):** os eventos chegam depois do *commit*; um veto assíncrono
  não pode ser falha fechada e acrescenta um protocolo entre módulos.
- **3 (decisão em `payments`):** obrigaria a expor em `SubscriptionLifecycle` uma
  transição terminal pública, ao alcance de todos os módulos que dependem de `billing`
  (`providers` incluído) — a operação mais perigosa da API —, e partiria a regra
  temporal (graça + tolerância + margem) entre dois módulos.
- **4 (SQL sobre `payment`):** `billing → payments` fecharia um ciclo com `payments →
  billing`; o ADR-0010 não o cobre.

**Testes obrigatórios** (`backend-payments`; integração com base de dados real,
`FakePaymentGateway`, implementação real da porta, relógio fixo; estado alcançado pelo
caminho de produção — `SubscriptionPeriodEndJob`/`SubscriptionCharging.charge`,
`ReconciliationJob`, `WebhookIngestService` —, nunca por `INSERT` em `payment` ou
`payment_gateway_event`, ADR-0011 D9):

1. **Reconciliação atrasada para além da margem → não cancela.** Renovação aberta com
   o gateway falso a responder `Pending`; sem webhook e sem correr a reconciliação;
   relógio em `grace_ends_at + LATE_PAYMENT_TOLERANCE + CANCEL_MARGIN + 1 min`;
   `GraceExpiryJob.run()` → 0 canceladas, subscrição `PAST_DUE`, nenhum
   `SubscriptionCancelled`.
2. **…e depois sucesso → continua.** O gateway falso passa a responder
   `Succeeded(at)` com `at` dentro da janela de D28; corre a reconciliação →
   subscrição `ACTIVE`, período `[ciclo, ciclo + 1 mês)`; novo `GraceExpiryJob.run()`
   → nada cancelado.
3. **…ou falha → cancela na execução seguinte.** Em alternativa a 2, o gateway falso
   responde `Failed`; reconciliação → pagamento `FAILED`; `GraceExpiryJob.run()` →
   `CANCELLED` e um `SubscriptionCancelled`.
4. **Evento verificado por aplicar retém.** Push fechado como `EXPIRED` pela
   reconciliação; chega um `SUCCESS` assinado por `WebhookIngestService` com uma falha
   injetada na aplicação (por exemplo, um *spy* do `ChargeOutcomeApplier` que lança
   uma vez), e o evento fica `RECEIVED` ou `FAILED`; `GraceExpiryJob.run()` depois da
   margem → não cancela; o reprocessamento da reconciliação aplica-o → `ACTIVE`.
5. **Teto.** Push vivo com o gateway falso `Unreachable`; relógio em `grace_ends_at +
   LATE_PAYMENT_TOLERANCE + CANCEL_HOLD_LIMIT + 1 min` → `CANCELLED`, com
   `GRACE_CANCEL_FORCED`; um `Succeeded` posterior → `TERMINAL`,
   `requires_manual_review = true`.
6. **Porta indisponível.** Implementação de teste que lança: candidatas dentro do
   teto não são canceladas, as forçadas são; o job não lança.
7. **Constantes:** `STUCK_AFTER_EXPIRY + EXPIRY_SLACK < CANCEL_HOLD_LIMIT`.

Os testes de `billing` que constroem o `GraceExpiryJob` diretamente passam a receber
um *stub* explícito da porta (código de teste; nunca em `src/main`). Os testes de D30
existentes (`graceJobDoesNotCancelBeforeTolerancePlusMarginAndCancelsJustAfterIt`,
etc.) mantêm-se com o *stub* "sem cobranças por resolver".

### D35 — Janela de cobrança de renovação: regra própria, não o literal de visibilidade (resolve #40)

**Problema.** `DefaultSubscriptionLifecycle.ticketFor` calcula `inGrace` em Java
(`PAST_DUE ∧ graceEndsAt > now`, relógio da aplicação), uma comparação com a graça
parecida com a sub-cláusula do literal de visibilidade (que usa `now()` da base de
dados). A revisão G5 perguntou se devia derivar do literal.

**Opções consideradas**

- **(a) Regra distinta, nomeada e num só sítio**, em Java.
- **(b) Derivar do literal:** `billing` publica a sub-cláusula de graça como fragmento
  SQL e `ticketFor` consulta a base de dados com o `now()` dela.

**Decisão: (a).**

- Nome da regra: **janela de cobrança de renovação** — o intervalo em que se pode
  **abrir** um push de renovação (bilhete) para o ciclo em dívida.
- Sítio único: `pt.servimatch.modules.billing.Subscription`,
  ```java
  /** Janela de cobrança de renovação (ADR-0018 D35). Não é visibilidade: ver D13. */
  public boolean renewalChargeWindowOpen(Instant now) {
      return status == SubscriptionStatus.PAST_DUE
              && graceEndsAt != null
              && now.isBefore(graceEndsAt);
  }
  ```
- `ticketFor` passa a `first || s.renewalChargeWindowOpen(now)`; o resto
  (pagador, preço acordado) não muda. A primeira cobrança (`PENDING`) não tem janela e
  fica fora do método.
- Fronteira estrita, no mesmo sentido do literal: no instante `grace_ends_at` a
  subscrição já não é visível nem pode abrir cobrança.
- Depois disto, **nenhuma** outra comparação Java de `graceEndsAt` com um instante em
  `billing` ou `payments`. As comparações SQL que ficam são três regras nomeadas,
  cada uma num sítio: visibilidade (`SubscriptionVisibilitySql`, D13), aceitação
  (`JdbcSubscriptionRepository.applyRenewalPayment`, D28) e cancelamento
  (`GraceExpiryJob`, D30/D34).

**Porque não é o literal de visibilidade.**

1. **Conjunto diferente.** O literal concede visibilidade a `ACTIVE` no período, e
   isso não abre cobrança. Só a sub-cláusula de graça coincide.
2. **Pergunta diferente.** A visibilidade responde "pode ser mostrado agora" (leitura,
   D13). A janela responde "pode pedir-se dinheiro para este ciclo" (escrita). Partilhar
   o literal ligaria uma mudança de política de visibilidade (por exemplo, encurtar a
   graça visível) à capacidade de cobrar, sem que ninguém o decidisse.
3. **Relógio coerente na cadeia de cobrança.** Abertura (`now`), `expires_at = now +
   TTL`, `paidAt = min(observado, expires_at)` e aceitação (`applyRenewalPayment`
   compara `:paidAt`, um parâmetro, não `now()`) usam **todos** o relógio da
   aplicação, e `openRenewalCycle` recebe o mesmo `now`. Derivar a janela do `now()`
   da base de dados introduziria, nessa cadeia, a mistura de relógios que a revisão
   queria eliminar. Como TTL ≤ `LATE_PAYMENT_TOLERANCE` (D28), todo o push aberto
   dentro da janela é aceitável.
4. **(b) mete uma ida à base de dados num caminho de escrita**, dentro da transação
   que bloqueia a linha (`lockById`), só para partilhar uma comparação.

**Testes obrigatórios** (`backend-payments`):

- Unitários de `Subscription.renewalChargeWindowOpen`: `PAST_DUE` com `graceEndsAt =
  now + 1 s` → `true`; `graceEndsAt = now` → `false`; `graceEndsAt = now − 1 s` →
  `false`; `PAST_DUE` com `graceEndsAt` nulo → `false`; `ACTIVE` → `false`;
  `PENDING` → `false`.
- Por `SubscriptionLifecycle.beginCharge` (caminho de produção): `PAST_DUE` dentro da
  graça → bilhete com `cycleStart = currentPeriodEnd`; `PAST_DUE` com a graça
  terminada (incluindo dentro da tolerância de D28) → vazio; `ACTIVE` sem renovação
  devida → vazio.

### Consequências negativas desta adenda

- **`PAST_DUE` "fantasma" pode durar até ~24 h 25 min** em degradação (antes, ~55
  min); nesse intervalo o prestador não consegue pagar nem voltar a subscrever, e a
  leitura de D30 nos clientes (`graceEndsAt` no passado = graça terminada) continua
  obrigatória. A visibilidade não é afetada (D13).
- **O teto reabre "pago e cancelado"** quando o gateway fica sem resposta mais de 24 h
  e o push acaba aprovado: limitado, e tratado por D16 com reembolso manual — que
  continua sem superfície operacional (F5).
- **`billing` deixa de arrancar sem `payments`**: o *bean* da porta é obrigatório, e
  os testes de `billing` passam a precisar de um *stub* explícito.
- **D34 acopla-se a três factos internos de `payments`**: o conjunto de estados vivos,
  os `processing_status` dos eventos e `RETRY_WINDOW`. Mudar qualquer um sem rever
  D34 reabre o defeito.
- **Dois mecanismos (estado e tempo) coexistem** no cancelamento: mais para raciocinar
  e testar.
- **D35 deixa dois relógios em regras vizinhas**: durante segundos, junto de
  `grace_ends_at`, um prestador pode estar invisível (relógio da base de dados) e ainda
  conseguir abrir cobrança (relógio da aplicação), ou o inverso. Aceite: a aceitação
  do pagamento tem 15 min de tolerância e a visibilidade não muda.
- **`renewalChargeWindowOpen` é público** num tipo exposto de `billing`; pode ser mal
  usado como visibilidade. O Javadoc proíbe-o e a revisão rejeita esse uso.

### Questões em aberto / gatilhos de reavaliação (adenda 3)

- **F3 — resolvida por D34.**
- **#40 (G5) — resolvida por D35.**
- **F1 e F5 mantêm-se.** F5 ganha um sinal: `GRACE_CANCEL_FORCED` é mais um aviso só
  em log.
- **Gatilho D34:** qualquer alteração aos estados vivos de `payment`, aos valores de
  `payment_gateway_event.processing_status` ou a `ReconciliationJob.RETRY_WINDOW` →
  rever a definição de "cobrança por resolver" no mesmo PR. Um `GRACE_CANCEL_FORCED`
  em produção → rever `CANCEL_HOLD_LIMIT`.
- **Gatilho D28 + D34:** se o sandbox mostrar que o gateway não impõe
  `expiration_datetime` (`TODO_PAYTEK`), o limite por `expires_at` enfraquece e o teto
  passa a ser o único limite; nesse caso, ADR novo para a regra de `paidAt`.

## Ligações

- iMaliWay — documentação da API (push, estado, webhooks, *Pay-By-Link*), lida em
  2026-12-19: https://imaliway.co.mz/doc2/doc.html
- RFC 2104 (HMAC): https://www.rfc-editor.org/rfc/rfc2104
- Spring Modulith — *Fundamentals* (`allowedDependencies`: o nome do módulo autoriza o
  pacote de base; interfaces nomeadas exigem `::`), lido em 2026-12-20, base de D34:
  https://docs.spring.io/spring-modulith/reference/fundamentals.html
- ITU-T E.164: https://www.itu.int/rec/T-REC-E.164
- JSON Schema 2020-12 core, §4.2.1 (o modelo de dados não distingue inteiros de
  outros números) e §6.3 (inteiros "SHOULD NOT" ter parte fracionária), lido em
  2026-12-20: https://json-schema.org/draft/2020-12/json-schema-core
- Estudo A3 (design-it-twice, três desenhos comparados): artefacto de trabalho do
  run `mozambique-market`, não versionado; as conclusões vinculativas estão neste
  ADR.
