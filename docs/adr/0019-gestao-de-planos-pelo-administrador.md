# ADR-0019: Gestão de planos de subscrição pelo administrador

- **Estado:** Aceite
- **Data:** 2026-12-19
- **Decisores:** humano (dono do produto), `arquiteto`
- **Relacionado:** ADR-0011 (D7, superfície `/v1/admin/**`), ADR-0013 (V15),
  ADR-0017, ADR-0018 (D8)
- **Decisões do ledger registadas:** D7, D8, D9, D26 (run `mozambique-market`);
  D20, D32 e D33 (provisória) na [adenda de 2026-12-20](#adenda--2026-12-20-d20-d32-d33)

## Contexto e Problema

Preços e limites dos planos vivem hoje na migração `V15`, em euros. O V15
justifica-o: *"preço e limites de plano são decisões de negócio auditáveis (…)
cada alteração deve ficar registada como um passo datado e revisto na história do
schema."*

A passagem para Moçambique (ADR-0017) obriga a fixar preços em `MZN` e o dono do
produto pediu que **o preço passe a ser gerido pelo administrador**, sem deploy.
Preço é dado de negócio, não código: num mercado novo vai ser ajustado várias vezes
nos primeiros meses.

Há duas tensões a resolver:

- Com renovação por push (ADR-0018), **cobrar a um subscritor um valor diferente do
  que aceitou** é risco direto de reclamação — o prestador vê o valor no USSD.
- Os **limites** (`max_categories`, `max_areas`, `ranking_boost`, `has_badge`) são o
  que diferencia os planos; alterá-los muda o que cada subscritor recebe.

## Fatores de Decisão

- Alterar preço sem migração nem deploy.
- Auditabilidade: quem mudou o quê e quando continua a ter de existir, agora fora
  da história do schema.
- Nunca cobrar por push mais do que foi aceite.
- Superfície mínima: não construir gestão de catálogo que ninguém pediu.
- `/v1/admin/**` já existe como superfície restrita a `ROLE_ADMIN` (ADR-0011 D7) e
  o padrão está na skill `admin-moderation-endpoint`.

## Opções Consideradas

1. **Manter preços em migração**, com uma migração nova por alteração.
2. **Preços em configuração** (`application*.yml`/variáveis de ambiente).
3. **Endpoint de administração** sobre os planos existentes, com auditoria.
4. **CRUD completo de planos** (criar, editar, arquivar).

## Decisão

### D7 — Endpoint de administração, escrita em `billing`, formulário na consola admin

- Superfície no contrato (trabalho do `api-contract`): **`/v1/admin/subscription-plans`**
  — listar todos os planos (incluindo inativos) e alterar um plano existente;
  restrita a `ROLE_ADMIN`; não-admin → `403`; valor inválido → `400` Problem
  Details. Segue o padrão da skill `admin-moderation-endpoint`.
- Escrita em **`billing`** (dono de `subscription_plan`), com registo em
  `AuditLog` (ator, plano, valores anterior e novo, `correlation_id`).
- Formulário na **consola admin do web** (`web/site/src/features/admin`).
- **Valores iniciais** na migração: Starter **500 MZN**, Professional **1 200 MZN**,
  Premium **2 500 MZN** por mês (`amountCents` em centavos: 50 000, 120 000,
  250 000). A partir daí, a migração deixa de ser o sítio onde o preço muda.

### D8 — O preço acordado no *checkout* é mantido

A subscrição guarda o **preço acordado** (montante e moeda) no momento do
*checkout*. Renovações cobram esse valor. Um preço novo aplica-se **só a
subscrições novas**. Para um subscritor existente passar a pagar outro preço tem de
existir uma subscrição nova.

### D9 — O que o administrador pode editar

Por **plano existente**: `price`, `name`, `max_categories`, `max_areas`,
`ranking_boost`, `has_badge`, `active`.

- **Não se criam planos** nem se apagam; desativar é `active = false`.
- **Moeda fixa `MZN`**: o campo de moeda não é editável.
- O preço tem de ser positivo e **≥ 10 MT** (1 000 centavos) — mínimo do iMaliWay
  para `amount` (ADR-0018). Abaixo disso o push seria recusado no gateway.
- **`ranking_boost` (`rankingBoost` no contrato) é um inteiro entre 0 e 100,
  inclusive** (ledger D26). Fora do intervalo → `400` Problem Details. O limite
  impede que um valor introduzido por engano faça o *boost* dominar a relevância
  do ranking.
- **Limites, `ranking_boost` e `has_badge` aplicam-se de imediato a todos os
  subscritores do plano** (regra de produto). O preço não: segue D8.

## Racional

A opção 1 deixa o preço refém de um ciclo de *release* e transforma uma decisão
comercial em trabalho de engenharia. A opção 2 tira a auditoria e põe um dado de
negócio num ficheiro de ambiente, editável por quem faz deploy, não por quem decide
preços. O CRUD completo (opção 4) é YAGNI: o produto tem três planos, e criar
planos traz decisões que ninguém tomou (o que acontece a quem migra de plano,
ordem de apresentação, planos sem preço). A opção 3 entrega o pedido com a
superfície mínima, reutiliza a fronteira `/v1/admin/**` já existente, e a
auditoria passa da história do schema para o `AuditLog`, onde fica ligada ao ator.

O preço acordado (D8) separa "o preço do plano" (para quem subscreve agora) de
"o que este prestador aceitou pagar", que é o que o push de renovação cobra. Os
limites ficam globais porque são a definição do produto: manter limites antigos por
subscritor criaria planos fantasma impossíveis de explicar.

## Consequências

**Positivas**

- Preço ajustável em minutos, com auditoria por ator.
- Nenhum prestador recebe um push com valor diferente do que aceitou.
- Superfície pequena: uma rota de listagem, uma de alteração, um formulário.

**Negativas / Custos**

- **A justificação do V15 deixa de valer para preços**: a história do schema já não
  é o registo das alterações de preço — o `AuditLog` passa a sê-lo, e tem de ter
  retenção compatível.
- **Coexistem vários preços por plano** (um por coorte de subscrição); relatórios de
  receita não podem multiplicar subscritores pelo preço do plano.
- **Baixar um limite afeta subscritores existentes.** Fica por decidir, no plano de
  implementação, o que acontece a um prestador que já tem mais categorias ou zonas
  do que o novo limite. Recomendação: o excedente **não é apagado**; o limite
  aplica-se a escritas novas até o prestador ficar abaixo dele.
- **Desativar um plano** não termina subscrições existentes; estas renovam ao preço
  acordado. Um plano inativo com subscritores é estado legítimo e a UI de admin tem
  de o mostrar.
- Uma alteração de preço por engano aplica-se a todos os *checkouts* seguintes até
  ser corrigida — não há fluxo de aprovação a dois.
- Abre mais uma rota `/v1/admin/**`, com testes de autorização próprios.
- **O teto de 100 é uma escolha de produto, não derivada do ranking**: se a
  fórmula de relevância mudar de escala, o intervalo tem de ser revisto em
  conjunto. Alargá-lo depois é aditivo; apertá-lo não é (ADR-0008).

## Alternativas rejeitadas

- **Preços em migração:** decisão comercial presa ao ciclo de *release*.
- **Preços em configuração:** sem auditoria e na mão errada.
- **CRUD completo de planos:** YAGNI; decisões de produto por tomar.
- **Atualizar o preço de todos os subscritores:** cobraria por push um valor não
  aceite (ADR-0018 D8).
- **Limites congelados por subscritor:** planos fantasma.
- **Moeda editável:** o mercado é monomoeda (ADR-0017).

## Adenda — 2026-12-20 (D20, D32, D33)

Decisões tomadas durante a implementação e a revisão do run `mozambique-market`
(plano 005b). **Refinam** este ADR sem o contradizer, pelo que se registam como
adenda; o texto acima fica como estava. A primeira fecha o ponto que as
Consequências deixavam "por decidir no plano de implementação".

### D20 — Limite só em adições

Os limites `max_categories` e `max_areas` passam a ter leitor em produção
(`providers`, ao gravar categorias e zonas `ADMIN_REGION` do prestador). Quando o
conjunto pedido excede o limite:

- o pedido é **aceite** se não acrescentar nenhum elemento novo (o prestador pode
  manter ou reduzir o excedente);
- é **rejeitado** (`422` Problem Details) se acrescentar algum — incluindo uma
  **troca** (tirar um e pôr outro) enquanto estiver acima do limite.

O excedente existente **nunca é apagado** por o administrador baixar um limite. É a
recomendação das Consequências, agora decisão. `null` no plano = ilimitado.

### D32 (emendada) — Que plano define os limites

- **Só uma subscrição `ACTIVE` ou `PAST_DUE`** define os limites, com o seu plano
  (mesmo que o plano tenha sido desativado — D9: desativar não termina subscrições).
- **Subscrição `PENDING` (ainda não paga) ou nenhuma** → aplicam-se os limites
  **mais restritivos entre os planos ativos**, por dimensão (o menor valor não nulo;
  ilimitado só se todos os planos ativos forem ilimitados).
- **Nenhum plano ativo** → nenhuma adição é permitida (falha fechada), com mensagem
  própria que distingue este caso do limite de plano.

**Porquê a emenda.** A primeira versão de D32 aceitava qualquer subscrição não
terminal. Uma `PENDING` num plano ilimitado desbloqueava adições; o prestador
apontava-a depois para o plano mais barato, pagava, e por D20 conservava o
excedente. O limite tem de vir de um plano **pago**, não de um plano **pedido**.

### D33 (PROVISÓRIA) — Mudança para um plano inferior mantém o excedente

Um prestador que passa de Premium para Starter **mantém** as categorias e zonas que
excedem o novo limite, com a mesma regra de D20 (pode manter ou reduzir, não
acrescentar). É a mesma consequência de o administrador baixar um limite, e o
código não distingue os dois casos.

**Estado: aceite provisoriamente; questão de produto em aberto para o dono do
produto.** O efeito prático é que um prestador pode subscrever Premium um mês,
configurar o máximo de categorias e zonas, e descer para Starter conservando-as ao
preço do plano inferior. Se o dono do produto decidir que a descida deve forçar a
redução (ou bloquear a descida enquanto houver excedente), a decisão entra num
**ADR novo** que substitui esta parte, com a regra de transição para quem já desceu.

### Consequências negativas desta adenda

- **D20 + D33 deixam um caminho de arbitragem**: subscrever o plano superior,
  configurar tudo, descer. Fechado para `PENDING` (D32), aberto para quem paga pelo
  menos um ciclo do plano superior — custo aceite até decisão de produto.
- **Um prestador novo sem subscrição só pode configurar o mínimo** do plano mais
  restritivo, o que pode fazer o *onboarding* parecer limitado antes do pagamento.
- **Desativar todos os planos bloqueia adições a todos os prestadores sem
  subscrição paga** — correto em falha fechada, mas operacionalmente surpreendente.
- **A regra lê o plano em `billing` a cada escrita** (`SubscriptionLifecycle`), sem
  cópia local (ADR-0011): mais uma leitura por gravação de perfil.

## Ligações

- iMaliWay — mínimo de 10 MT em `amount`, lido em 2026-12-19:
  https://imaliway.co.mz/doc2/doc.html
- ISO 4217 (MZN): https://www.iso.org/iso-4217-currency-codes.html
- RFC 9457 (Problem Details): https://www.rfc-editor.org/rfc/rfc9457
