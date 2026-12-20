# ServiMatch

Marketplace B2C que liga clientes a prestadores de serviços locais em Moçambique.
Este ficheiro é o **glossário** do domínio: o vocabulário que código, contrato e
documentação usam com o mesmo significado. Não é especificação nem registo de
decisões — a arquitetura vive em `docs/ARQUITETURA.md` e as decisões em
`docs/adr/`.

## Language

### Subscrição e elegibilidade

**Subscrição**:
O compromisso de pagamento periódico de um prestador que lhe concede
visibilidade no marketplace. Um prestador tem no máximo uma subscrição não
terminal.
_Avoid_: plano (é o produto, não o compromisso), assinatura

**Plano**:
O produto subscritível — nome, preço e periodicidade. Existe independentemente
de qualquer prestador o ter subscrito. O preço de um plano é o preço **para quem
subscreve agora**: um subscritor paga o preço vigente no momento em que subscreveu
e mantém-no enquanto a subscrição não terminar (alterar o preço do plano nunca
altera o de quem já subscreveu).
_Avoid_: subscrição, pacote, tier

**Preço acordado**:
O preço guardado na subscrição no momento do *checkout*, e o único que as
renovações dessa subscrição cobram. Refina **Plano**: o preço do plano é o de quem
subscreve agora; o preço acordado é o de quem já subscreveu.
_Avoid_: preço do plano (é o preço para quem subscreve agora), preço atual

**Visibilidade**:
O facto de um prestador poder ser encontrado e contactado no marketplace agora.
Resolve-se sempre na leitura, a partir do estado da subscrição, do período
corrente e do período de graça — nunca de estado projetado.
_Avoid_: ativo, elegível (ambíguo com aprovação), publicado

**Elegibilidade**:
A conjunção de dois factos com donos distintos: **visibilidade** (facto de
`billing`) e **aprovação** (facto de `providers`). Nenhum dos dois é autoridade
sobre o outro.
_Avoid_: usar como sinónimo de qualquer um dos dois factos isolados

### Cancelamento

O termo é ambíguo em linguagem corrente e designa dois factos diferentes, com
consequências opostas para a visibilidade. Nunca usar "cancelamento" sozinho num
identificador ou numa mensagem.

**Não-renovação** (`cancelAtPeriodEnd`):
A intenção declarada pelo prestador de não renovar no fim do período corrente.
**Não** afeta a visibilidade: o período está pago e mantém-se até ao fim.
_Avoid_: cancelamento, cancelado, cancelamento pendente

**Cancelamento** (`CANCELLED`):
O estado terminal em que a subscrição deixou de existir e a visibilidade cessou.
Alcançado no fim do período após uma não-renovação, ou por esgotamento do
período de graça sem pagamento.
É o **único** estado terminal da subscrição (ADR-0018 D29, adenda 2).
_Avoid_: expirado, suspenso

**Período corrente**:
O intervalo pago pelo qual a subscrição concede visibilidade. Um estado que
concede visibilidade com o período terminado **não** concede visibilidade — os
dois factos são exigidos em conjunto —, com uma única exceção: a subscrição em
**período de graça**. O período seguinte começa onde o anterior acabou, mesmo que
o pagamento chegue durante a graça.
_Avoid_: ciclo, mês, validade

**Período de graça**:
Os 3 dias em `PAST_DUE` que se seguem ao push de renovação, durante os quais a
subscrição continua a conceder visibilidade à espera do pagamento. Esgotado sem
pagamento, leva ao **Cancelamento**.
_Avoid_: suspensão, tolerância (é a janela de aceitação que se segue à graça),
atraso

**Tolerância de pagamento tardio** (`LATE_PAYMENT_TOLERANCE`):
Os 15 minutos (igual ao TTL do push) depois do fim do período de graça durante os
quais um pagamento de renovação ainda é **aceite**. Conta o instante do pagamento —
limitado à expiração do push —, não o instante em que o observamos. **Não**
prolonga a visibilidade, que termina com a graça.
_Avoid_: graça, prazo extra, período de tolerância

**Margem de cancelamento** (`CANCEL_MARGIN`):
A folga de 30 minutos, depois da tolerância de pagamento tardio, antes de uma
subscrição em graça esgotada passar a **Cancelamento** — dá à reconciliação tempo
de recuperar um pagamento cujo evento se perdeu. Não aceita pagamentos nem concede
visibilidade; só atrasa a consolidação do estado. Desde ADR-0018 D34 é a segunda
linha: a primeira é a **cobrança por resolver**.
_Avoid_: tolerância, graça

**Janela de cobrança de renovação**:
O intervalo em que se pode **abrir** um push de renovação para o ciclo em dívida:
subscrição em `PAST_DUE` antes de terminar o período de graça (ADR-0018 D35). Não é
visibilidade — o prestador visível em `ACTIVE` não abre cobrança — nem é a
tolerância de pagamento tardio, que diz até quando o pagamento de um push já aberto
é **aceite**.
_Avoid_: graça (é a regra de visibilidade), janela de aceitação

**Cobrança por resolver**:
Uma cobrança da subscrição cujo desfecho a reconciliação ainda pode mudar: um
**push vivo** (de qualquer ciclo) ou um **evento de gateway** verificado ainda por
aplicar dentro da janela de reprocessamento. Enquanto existir, a graça esgotada não
passa a **Cancelamento**, até ao **limite de retenção** (ADR-0018 D34).
_Avoid_: pagamento pendente (ambíguo com subscrição `PENDING`), push pendente

**Limite de retenção** (`CANCEL_HOLD_LIMIT`):
As 24 horas, contadas depois da tolerância de pagamento tardio, para além das quais
uma subscrição com graça esgotada passa a **Cancelamento** mesmo com cobrança por
resolver. Impede que um push preso mantenha `PAST_DUE` para sempre.
_Avoid_: margem (é `CANCEL_MARGIN`), prazo

### Limites do plano

**Limite só em adições**:
Os limites de categorias e de zonas de um plano só impedem **acrescentar**: um
prestador acima do limite (porque o administrador o baixou ou porque desceu de
plano) mantém o que tem e pode reduzir, mas não acrescenta nem troca.
_Avoid_: corte, remoção automática, limite retroativo

**Limite sem subscrição**:
Os limites aplicados a um prestador sem subscrição paga (`ACTIVE`/`PAST_DUE`) —
nenhuma, ou uma ainda `PENDING`: os mais restritivos entre os planos ativos. Sem
planos ativos, nenhuma adição é permitida.
_Avoid_: plano gratuito, plano por omissão (não existe tal plano)

### Pagamentos

**Gateway**:
O fornecedor externo que cobra (hoje, o iMaliWay, sobre carteiras móveis). O
domínio fala com ele através da *port* `PaymentGateway` e nunca conhece a sua
identidade acima dessa fronteira — o cliente HTTP nunca ramifica por gateway.
_Avoid_: provedor, PSP, processador, operador (é a rede móvel, não o gateway)

**Número pagador** (`payerMsisdn`):
O número de carteira móvel que paga a subscrição; facto de `billing`, indicado no
primeiro *checkout* e alterável pelo prestador.
_Avoid_: telefone do prestador, contacto

**Push de renovação**:
O pedido de pagamento enviado ao número pagador no fim do período, que o
prestador aprova no telemóvel. É a única forma de uma subscrição se renovar.
_Avoid_: débito automático, cobrança recorrente

**Push vivo**:
Um pedido de pagamento já enviado (ou a ser enviado) ao gateway, com referência
nossa, ainda sem desfecho — pagamento em `SUBMITTING` ou `PENDING`. Há **no
máximo um** por subscrição e ciclo; um novo só depois de o anterior ter desfecho.
_Avoid_: cobrança pendente (ambíguo com subscrição `PENDING`), pedido em curso

**Autosserviço**:
As ações que o prestador faz sobre a própria subscrição sem intervenção humana —
declarar ou retirar a não-renovação, alterar o número pagador, pagar agora.
Oferecidas pelo ServiMatch, não por uma página do gateway.
_Avoid_: portal, gerir no gateway

**Evento de gateway**:
Uma notificação recebida do gateway, verificada por assinatura e guardada de
forma idempotente antes de qualquer efeito no domínio. Um evento não verificado
não é um evento — é uma tentativa.
_Avoid_: webhook (é o mecanismo de entrega, não o facto), notificação

### Território

**Distrito** (`regionCode`):
A unidade de cobertura e de matching por região, identificada pelo P-code admin2
do OCHA COD-AB (`MOZ.NNN.NNN`; 161 distritos, incluindo os distritos municipais da
cidade de Maputo e as cidades que a fonte trata como distrito). É o nível com que o
prestador diz onde trabalha e o único código de região que o cliente envia.
_Avoid_: concelho, região, município, código postal

**Província**:
O agrupamento de distritos (`provinceCode`, ISO 3166-2:MZ); a cidade de Maputo
conta como província.
_Avoid_: distrito (nível diferente), estado, região

**Província derivada**:
A província de uma morada é sempre a do seu distrito. O cliente pode omiti-la; se a
enviar e não coincidir com a do distrito, o pedido é recusado. Nunca é escolhida
independentemente do distrito.
_Avoid_: província indicada, província do utilizador

**Exposição `ZONE`**:
A vista reduzida da morada de um pedido que qualquer prestador recebe: cidade,
distrito, província e país, com coordenadas arredondadas a uma grelha fixa — sem
`line1`/`line2` (bairro e ponto de referência identificam a casa). O dono do pedido
e o administrador recebem a morada completa (`EXACT`).
_Avoid_: morada parcial, morada anonimizada
