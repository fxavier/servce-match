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
_Avoid_: expirado (`EXPIRED` é o fim de período sem tentativa de renovação, não
o mesmo facto), suspenso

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
_Avoid_: suspensão, tolerância, atraso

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

**Distrito**:
A unidade de cobertura e de matching por região (`regionCode`, P-code oficial).
É o nível com que o prestador diz onde trabalha.
_Avoid_: concelho, região, município

**Província**:
O agrupamento de distritos (`provinceCode`, ISO 3166-2:MZ); a cidade de Maputo
conta como província.
_Avoid_: distrito (nível diferente), estado, região
