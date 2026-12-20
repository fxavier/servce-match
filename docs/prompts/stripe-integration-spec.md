# Spec — Pôr a integração Stripe a funcionar de facto

> Estado: **SUBSTITUÍDO** pelo [ADR-0018](../adr/0018-pagamentos-imaliway-e-renovacao-por-push.md)
> (iMaliWay; Stripe, Eupago e IfthenPay removidos — ADR-0017). **Não implementar.**
> Mantido só como registo histórico; nenhum agente o deve tomar como tarefa.
> ADR relacionados: [0007](../adr/0007-pagamentos-multi-gateway.md),
> [0011](../adr/0011-elegibilidade-do-prestador-resolvida-na-leitura.md),
> [0014](../adr/0014-versao-da-api-stripe-fixada-no-codigo.md),
> [0015](../adr/0015-autosservico-de-subscricao-e-nao-renovacao.md),
> [0016](../adr/0016-testes-de-integracao-de-gateway-com-payloads-capturados.md)
> Vocabulário: [CONTEXT.md](../../CONTEXT.md)

---

## Problem Statement

A integração Stripe está escrita de ponta a ponta — adaptador, verificação de
assinatura, receção idempotente de eventos, reconciliação, contrato OpenAPI e
ecrã de subscrição — e **nunca falou com a Stripe real**. Todos os testes usam
payloads escritos à mão que codificam a mesma suposição que o código.

O resultado é um sistema que aparenta estar completo e que, apontado a uma conta
Stripe criada hoje, falha assim:

- O **primeiro** pagamento funciona. Parece sucesso.
- A **renovação** é silenciosamente ignorada: a Stripe removeu `invoice.subscription`
  na versão `2025-03-31.basil` e o adaptador continua a lê-lo. O evento fica
  `IGNORED`, a reconciliação não reprocessa `IGNORED`, e o *job* de fim de período
  termina a subscrição.
- **Um prestador que continua a ser cobrado todos os meses perde visibilidade de
  forma permanente, e nada no sistema dá por isso.**

Existem mais quatro defeitos da mesma família, nenhum detetável pelos testes
atuais:

1. A reconciliação consulta a *Checkout Session* (objeto histórico que lê `paid`
   para sempre) em vez da subscrição no gateway. Uma subscrição em `PAST_DUE` é
   reposta em `ACTIVE` a cada passagem, pelo que o `PastDueSweepJob` — que
   seleciona por `PAST_DUE` — **nunca a vê**. A janela de tolerância torna-se o
   limbo indefinido que não devia ser.
2. `gateway_customer_id` **nunca é preenchido**: lê-se `customer` da resposta de
   criação da sessão, onde ainda é `null`.
3. `Idempotency-Key` está declarado no contrato e é **ignorado** pelo *handler*.
   Dois cliques criam duas subscrições e dois *checkouts*.
4. Não existe forma de um prestador **cancelar** nem de **atualizar o cartão**.
   O motivo mais comum para uma subscrição saudável morrer não tem caminho de
   resolução no produto.

## Solution

Fechar a distância entre "o código existe" e "o dinheiro move-se e o domínio
reflete-o", em quatro frentes:

1. **Declarar a versão da API** que o adaptador fala, e ler os campos movidos nas
   duas formas (ADR-0014). Deixa de haver acoplamento a configuração invisível.
2. **Corrigir os quatro defeitos** acima, cada um com o teste que falha antes e
   passa depois.
3. **Delegar o autosserviço** (cancelamento, meio de pagamento, faturas) à página
   alojada pelo gateway, modelada como capacidade opcional da *port* (ADR-0015).
   A **não-renovação** passa a ser um facto visível ao prestador sem tocar na
   semântica de visibilidade.
4. **Substituir as *fixtures* escritas à mão por capturas reais** e acrescentar
   uma suíte viva agendada que deteta divergência de formato e configuração
   remota alterada (ADR-0016).

O critério de conclusão não é "o primeiro pagamento funciona": é o **ciclo de
vida completo** — renovação, falha, tolerância, não-renovação e cancelamento —
forçado com *test clocks* da Stripe, em horas em vez de meses.

## User Stories

### Subscrever

1. Como **prestador**, quero subscrever um plano e ser levado ao pagamento, para
   passar a ter visibilidade no marketplace.
2. Como **prestador**, quero que o preço que pago seja o que vi na página de
   preços, para não ser surpreendido na fatura.
3. Como **prestador**, quero que a minha subscrição só fique ativa depois do
   pagamento confirmado, para que o estado que vejo seja verdade.
4. Como **prestador**, quero que carregar duas vezes em "Subscrever" não crie
   duas subscrições nem me cobre duas vezes.
5. Como **prestador**, quero que, se abandonar o *checkout* e voltar, me seja
   apresentada a mesma subscrição pendente em vez de outra nova.
6. Como **prestador**, quero ser efetivamente redirecionado para a página de
   pagamento, e não ver o URL impresso no ecrã.
7. Como **plataforma**, quero recusar um plano inexistente ou inativo antes de
   contactar o gateway, para não criar estado órfão.
8. Como **plataforma**, quero que o destino de regresso após o pagamento seja
   validado contra uma lista de domínios próprios, para não entregar a um
   terceiro um redirecionamento escolhido pelo cliente.

### Renovação e período

9. Como **prestador**, quero que a renovação mensal mantenha a minha visibilidade
   sem qualquer ação minha.
10. Como **prestador**, quero que o período que a plataforma regista coincida com
    o período que a Stripe cobra, para não perder visibilidade num dia em que
    paguei.
11. Como **plataforma**, quero associar um evento de renovação à subscrição certa
    mesmo quando o evento não traz o nosso identificador, para que renovações não
    se percam.
12. Como **plataforma**, quero que a ordem de chegada dos eventos do primeiro
    ciclo não altere o resultado, porque a Stripe não garante ordem.
13. Como **plataforma**, quero registar o período real vindo do gateway em vez de
    assumir trinta dias, para que meses de 28 e 31 dias não produzam desvio.

### Falha de pagamento e tolerância

14. Como **prestador**, quero ser marcado em tolerância — e não cortado de
    imediato — quando um pagamento falha, para ter oportunidade de corrigir.
15. Como **prestador**, quero manter a visibilidade durante a janela de
    tolerância, porque ainda posso resolver a situação.
16. Como **prestador**, quero saber que o meu pagamento falhou e o que fazer, em
    vez de descobrir pela ausência de contactos.
17. Como **plataforma**, quero que uma subscrição cujo pagamento falhou
    definitivamente chegue a **cancelamento**, e não fique indefinidamente entre
    estados.
18. Como **plataforma**, quero que a reconciliação nunca reponha em `ACTIVE` uma
    subscrição por ler um objeto histórico congelado.

### Autosserviço, não-renovação e cancelamento

19. Como **prestador**, quero cancelar a minha subscrição sem falar com ninguém.
20. Como **prestador**, quero atualizar o cartão quando expira, para não perder
    visibilidade por um motivo trivial.
21. Como **prestador**, quero consultar as minhas faturas.
22. Como **prestador**, quero que cancelar signifique **não renovar**: mantenho o
    que paguei até ao fim do período.
23. Como **prestador**, quero ver "ativa até <data> · não renova" depois de
    cancelar, para ter confirmação de que o pedido foi registado.
24. Como **prestador**, quero poder retomar a renovação antes do fim do período,
    revertendo a não-renovação.
25. Como **prestador**, quero que a plataforma só me mostre "Gerir subscrição"
    quando o meu meio de pagamento o permite, para não encontrar um botão morto.
26. Como **prestador em Multibanco**, quero uma mensagem que explique a ausência
    de autosserviço, em vez de um erro.
27. Como **plataforma**, quero que a página de autosserviço seja pedida apenas
    quando o prestador carrega no botão, e não em cada leitura da subscrição.
28. Como **plataforma**, quero que o cancelamento no gateway se reflita no meu
    domínio mesmo quando iniciado fora da minha aplicação.

### Visibilidade e elegibilidade

29. Como **cliente**, quero encontrar apenas prestadores com subscrição válida,
    para não contactar quem não pode responder.
30. Como **plataforma**, quero que a semântica de visibilidade continue a ter um
    único literal, para que a regra não volte a divergir entre módulos.
31. Como **plataforma**, quero que a não-renovação **não** altere a visibilidade,
    porque o período está pago.
32. Como **prestador**, quero que a minha visibilidade cesse no fim do período
    após não-renovação, nem antes nem muito depois.

### Integridade dos eventos de gateway

33. Como **plataforma**, quero recusar qualquer evento cuja assinatura não
    verifique, e nunca ativar uma subscrição a partir dele.
34. Como **plataforma**, quero que uma reentrega do mesmo evento não produza
    efeito duplicado.
35. Como **plataforma**, quero que um evento forjado não possa ocupar a chave de
    um evento genuíno que ainda não chegou.
36. Como **plataforma**, quero que um evento fora de ordem não retroceda o estado
    da subscrição.
37. Como **plataforma**, quero que um tipo de evento desconhecido seja registado
    e ignorado, nunca causando erro.
38. Como **plataforma**, quero que um evento que não conseguiu ser associado a
    uma subscrição seja recuperável, e não fique perdido.

### Versão da API e resistência a mudanças do fornecedor

39. Como **equipa**, quero que a versão da API do gateway esteja escrita no
    repositório, para ser revista em *code review* e não herdada de um
    *dashboard*.
40. Como **equipa**, quero que o adaptador funcione em contas fixadas em versões
    diferentes, porque desenvolvimento, CI e produção não foram criados no mesmo
    dia.
41. Como **equipa**, quero que subir a versão da API seja uma alteração de código
    deliberada, acompanhada dos testes que a exercitam.

### Testes e deteção de deriva

42. Como **engenheiro**, quero que os payloads de teste sejam capturas de eventos
    reais, para que um teste possa falhar quando o fornecedor muda.
43. Como **engenheiro**, quero exercitar renovação, falha e cancelamento sem
    esperar um mês.
44. Como **engenheiro**, quero que a CI de cada PR seja rápida, offline e sem
    segredos de terceiros.
45. Como **equipa**, quero ser avisada quando o formato entregue pelo fornecedor
    divergir das capturas.
46. Como **equipa**, quero que a configuração remota vinculativa — cancelamento
    no fim do período, autosserviço ativo — seja verificada por um teste, porque
    não aparece em revisão de código.
47. Como **agente implementador**, quero que cada defeito corrigido tenha um
    teste que falha antes e passa depois, para provar que a correção é real.

## Implementation Decisions

### D1 — Versão da API declarada no código (ADR-0014)

- O adaptador Stripe envia `Stripe-Version` em **todos** os pedidos de saída. A
  versão é uma **constante do código**, não variável de ambiente: faz parte do
  contrato que o *parsing* implementa e não deve ser alterável sem alterar o
  código que a acompanha.
- O *endpoint* de webhook na Stripe é configurado com a mesma versão.
- **Leitura tolerante**: o identificador de subscrição em objetos `Invoice` lê-se
  de `parent.subscription_details.subscription` com recurso ao legado
  `subscription`. O mesmo princípio aplica-se ao período, que em Basil deixou de
  estar ao nível da subscrição e passou para o nível do item.
- A escolha da versão concreta a fixar fica ao critério de quem implementa,
  desde que seja a mesma nos pedidos e no *endpoint*, e esteja escrita num único
  sítio.

### D2 — Resolução de subscrição a partir de eventos de renovação

- `resolveSubscriptionId` passa a encontrar a subscrição pelo
  `gateway_subscription_id` também quando o evento é de fatura, o que exige que
  esse identificador tenha sido guardado no primeiro ciclo.
- Um evento verificado que não consiga ser associado **não** pode terminar em
  estado não recuperável: ou fica elegível para reprocessamento pela
  reconciliação, ou a reconciliação passa a considerar também eventos ignorados
  por ausência de associação. Um evento genuíno e pago nunca se perde.

### D3 — Período real, não presumido

- O fim do período do primeiro ciclo deixa de ser `agora + 30 dias`. Obtém-se do
  gateway (consultando a subscrição após a conclusão do *checkout*, ou do evento
  de fatura correspondente), pelo que o resultado é independente da ordem de
  chegada dos eventos.
- A leitura do período respeita D1 (o campo mudou de nível em Basil).

### D4 — Reconciliação contra o objeto certo (decisão de grelha)

- `PaymentGateway.reconcile` deixa de receber uma *string* opaca. Passa a receber
  uma referência estruturada com **ambos** os identificadores disponíveis —
  o da subscrição no gateway e o do último pagamento — e é o **adaptador** que
  escolhe qual usar.
- Elimina-se a inspeção de prefixo (`startsWith("sub_")`) dentro do adaptador e a
  necessidade de o chamador conhecer convenções de identificadores da Stripe.
- Stripe consulta a subscrição quando a tem; Eupago/IfthenPay, que não têm objeto
  de subscrição, usam a referência de pagamento.

### D5 — Autosserviço como capacidade opcional da *port* (ADR-0015)

- `PaymentGateway` ganha duas operações, deliberadamente separadas:
  - `supportsSelfService()` — respondida **sem rede**, pelo próprio adaptador.
    Alimenta a leitura da subscrição para que o cliente saiba se deve mostrar
    "Gerir subscrição" **sem descobrir qual é o gateway**.
  - `createSelfServiceSession(...)` — devolve o URL da página alojada, chamada
    **apenas** quando o prestador carrega no botão. Ausência de capacidade
    devolve vazio, traduzido em Problem Details (RFC 9457), nunca em 500.
- Novo endpoint no contrato para criar a sessão de autosserviço, e novo campo na
  leitura da subscrição para a capacidade. **Alterações de contrato são feitas
  pelo agente `api-contract`.**
- O cliente nunca ramifica por gateway.

### D6 — Cancelamento no fim do período, e não-renovação como campo

- A página de autosserviço é configurada para cancelar **no fim do período**.
  É a única configuração compatível com a máquina de estados documentada.
- `Subscription` ganha `cancelAtPeriodEnd`, alimentado pelo tratamento de
  `customer.subscription.updated` (hoje tratado como não reconhecido).
- **Não** se acrescenta estado ao enum de estados. `GRANTING_STATUSES` deriva de
  `grantsVisibility()` e propaga-se a `matching` e `search` (ADR-0011 D4):
  acrescentar um estado obrigaria a re-auditar um invariante de segurança para
  resolver um problema de apresentação.
- A **visibilidade não muda** com a não-renovação.

### D7 — Identificador de cliente no gateway

- `customer` passa a ser extraído do evento de conclusão do *checkout* (onde já
  está preenchido) e guardado, em vez do `null` atual. Sem isto, D5 não tem por
  onde criar a sessão.

### D8 — Unicidade da subscrição, garantida no schema

- Índice único parcial: **no máximo uma subscrição não terminal por prestador**.
  Ficheiro de migração é do agente `db-migrations`; a semântica é de `billing`.
- A criação de subscrição devolve a subscrição pendente existente (e o seu
  *checkout*) em vez de criar uma segunda.
- `Idempotency-Key` continua a ser honrado como **segunda** camada, porque o
  contrato o promete; a garantia primária é a restrição na base de dados, que
  vale sob concorrência e entre instâncias.

### D9 — Preço: uma única fonte de verdade

- Mantém-se o envio do preço no momento do *checkout* a partir da base de dados.
  **Não** se criam objetos de preço configurados no gateway: isso colocaria o
  valor monetário em dois sistemas que podem divergir em silêncio.
- Consequência agora **deliberada e documentada**: alterar o preço de um plano
  nunca altera o preço de quem já subscreveu (ver `CONTEXT.md`, *Plano*).
- Custo aceite: o *dashboard* do gateway acumula produtos duplicados e a troca de
  plano na página de autosserviço não fica disponível. Quando for pretendida,
  o caminho é uma tabela de mapeamento `plano × gateway → preço externo`, nunca
  uma coluna específica de um gateway na tabela de planos.

### D10 — Destino de regresso validado

- O destino de regresso após pagamento passa a ser validado contra uma lista de
  domínios próprios. Um valor não permitido é recusado, não silenciosamente
  substituído.

### Fronteiras de propriedade

A implementação atravessa quatro agentes (CLAUDE.md §3). Nenhum escreve fora do
seu âmbito:

| Âmbito | Agente |
|---|---|
| Adaptador, reconciliação, ingestão de eventos, ciclo de vida | `backend-payments` |
| Novo endpoint e campos no contrato OpenAPI | `api-contract` |
| Índice único parcial e coluna de não-renovação | `db-migrations` |
| Redirecionamento e ecrã de gestão de subscrição | `web-site` |
| Suíte viva agendada e gestão de segredos | `platform-infra` |

## Testing Decisions

### O que é um bom teste aqui

Um bom teste observa **comportamento externo**: o que um prestador vê ao ler a
sua subscrição, o código HTTP devolvido, se um prestador aparece ou não nos
resultados. Não observa nomes de métodos, ordem de chamadas nem linhas de
tabelas.

A regra dominante desta *spec* (ADR-0016): **um payload de teste que não tenha
origem numa captura de evento real é um defeito de teste.** Foi exatamente uma
*fixture* escrita à mão que deixou o defeito de renovação invisível durante
meses. Não se escreve à mão o que o fornecedor nos pode dizer.

### Seam único

Toda a cobertura nova assenta no **limite HTTP da aplicação**, na classe de
integração de pagamentos já existente: pedidos via MockMvc, Postgres real, e a
API de saída do gateway servida por um servidor HTTP local.

- **Entrada**: criação de subscrição, entrega de eventos de gateway com payloads
  capturados, leitura da subscrição, criação de sessão de autosserviço.
- **Saída**: URL base do gateway apontado ao *stub* local.
- **Asserções**: através da **leitura pública da subscrição**, nunca por consulta
  direta às tabelas.

Os *jobs* de reconciliação e de varrimento não são desencadeados por HTTP: são
invocados diretamente no teste, mas o que se observa continua a ser a leitura
pública. O *seam* de observação mantém-se **um**.

### Alterações à cobertura existente

- **Retirar** o teste unitário do adaptador Stripe. O seu propósito é um payload
  escrito à mão — a prática que esta *spec* classifica como defeito. A cobertura
  sobe para o *seam* HTTP com *fixtures* capturadas.
- **Manter** o teste de verificação de assinatura: é função pura, fronteira de
  segurança, e os casos de limite (janela de tolerância, cabeçalho malformado)
  exprimem-se melhor em unidade.
- Os testes existentes de ciclo de vida, visibilidade e *jobs* mantêm-se; onde
  usem payloads escritos à mão, passam a usar capturas.

### Cenários obrigatórios

Cada defeito descrito no *Problem Statement* tem de ter um teste que **falha
antes da correção**:

1. Renovação com o formato atual do fornecedor mantém a subscrição visível.
2. Subscrição em tolerância cujo pagamento falha definitivamente chega a
   cancelamento — provando que a reconciliação não a repõe.
3. Sessão de autosserviço criada com sucesso — provando que o identificador de
   cliente foi guardado.
4. Duas criações concorrentes de subscrição produzem uma só subscrição e um só
   *checkout*.
5. Não-renovação mantém a visibilidade até ao fim do período, e só então cessa.
6. Evento com assinatura inválida não ativa nada.
7. Reentrega do mesmo evento não produz efeito duplicado.
8. Evento fora de ordem não retrocede o estado.
9. Gateway sem autosserviço devolve Problem Details, não 500.
10. Destino de regresso não permitido é recusado.

### Suíte viva (cadência separada, nunca em PR)

Repete o ciclo completo contra a conta de teste real, usando *test clocks* para
forçar renovação, falha e cancelamento sem esperar um mês. Falha quando o
formato divergir das capturas **ou** quando a configuração remota vinculativa
(cancelamento no fim do período, autosserviço ativo) tiver sido alterada.

Precisa de dono: uma suíte agendada cujas falhas ninguém observa é ruído, não
proteção.

### Prior art no repositório

- Integração HTTP com Postgres real e *stub* local do gateway — a classe de
  integração de pagamentos existente é o modelo direto.
- Testes de *job* com base de dados real — reconciliação, varrimento de tolerância
  e fim de período.
- Máquina de estados da subscrição em teste de unidade.
- Regra de visibilidade em teste de unidade sobre o fragmento SQL único.
- **CLAUDE.md §5 / ADR-0011 D9**: um teste leva o sistema ao estado pelo caminho
  de produção. `INSERT` direto só é tolerável se existir, no mesmo conjunto, um
  teste que exercite a transição que produz esse estado.

## Out of Scope

- **Ir para produção.** Esta *spec* cobre modo de teste. Chaves de produção,
  rotação de segredos, URL público de webhook e postura PCI/SCA são trabalho
  separado.
- **Adotar o SDK oficial da Stripe.** O adaptador continua a falar HTTP
  diretamente; trocar por SDK é refactor sem capacidade nova.
- **Troca de plano** (*upgrade*/*downgrade*) e proporcionalidade. Depende de
  preços configurados no gateway, explicitamente adiado em D9.
- **Períodos de experiência, cupões e descontos.**
- **Eupago/IfthenPay.** Os defeitos corrigidos são do adaptador Stripe; o padrão
  de teste de ADR-0016 aplica-se-lhes depois, em trabalho próprio.
- **Faturação fiscal portuguesa** (série, ATCUD, comunicação à AT).
- **Notificações ao prestador** sobre falha de pagamento e fim de tolerância.
  A história 16 fica registada, mas o canal (email/push) é trabalho de
  `notifications`.
- **Mobile.** O ecrã de subscrição em Flutter não é alterado nesta *spec*.
- **PayPal**, que continua sem adaptador (ADR-0007).

## Further Notes

- **A ordem importa.** D1 (versão e leitura tolerante) precede tudo: sem ela, as
  capturas de eventos são feitas contra uma forma que o código não sabe ler, e os
  restantes testes falham por motivo errado.
- **Capturar antes de corrigir.** Conduzir o ciclo real com *test clocks* e gravar
  os payloads é o primeiro passo prático: são esses ficheiros que fazem os testes
  falharem pelos motivos certos.
- **Duas configurações remotas passam a ser vinculativas** — cancelamento no fim
  do período e autosserviço ativo. Não aparecem em revisão de código e falham em
  silêncio. Só a suíte viva as protege.
- **O modo de falha desta família de defeitos é sempre o mesmo** (CLAUDE.md §5):
  verde durante meses e desligado. A pergunta de revisão a fazer em cada correção
  é a de ADR-0011 D9 — *toda a coluna lida por um predicado de decisão tem, em
  produção, pelo menos um escritor identificável?* `cancel_at_period_end` e
  `gateway_customer_id` são exatamente colunas desse tipo, e é por isso que D6 e
  D7 exigem o evento que as escreve, não apenas a coluna.
- **O ecrã de subscrição imprime hoje o URL de pagamento como texto**, com a nota
  "em produção seria redirecionado". É uma linha a mudar, mas é a diferença entre
  um fluxo demonstrável e um que ninguém pode usar.
