# ServiMatch

Marketplace B2C que liga clientes a prestadores de serviços locais em Portugal.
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

**Visibilidade**:
O facto de um prestador poder ser encontrado e contactado no marketplace agora.
Resolve-se sempre na leitura, a partir do estado da subscrição e do período
corrente — nunca de estado projetado.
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
Alcançado no fim do período após uma não-renovação, ou por esgotamento da janela
de `PAST_DUE`.
_Avoid_: expirado (`EXPIRED` é o fim de período sem tentativa de renovação, não
o mesmo facto), suspenso

**Período corrente**:
O intervalo pago pelo qual a subscrição concede visibilidade. Um estado que
concede visibilidade com o período terminado **não** concede visibilidade — os
dois factos são exigidos em conjunto.
_Avoid_: ciclo, mês, validade

### Pagamentos

**Gateway**:
O fornecedor externo que cobra (Stripe, Eupago/IfthenPay). O domínio fala com
ele através da *port* `PaymentGateway` e nunca conhece a sua identidade acima
dessa fronteira — o cliente HTTP nunca ramifica por gateway.
_Avoid_: provedor, PSP, processador

**Autosserviço**:
A capacidade de um gateway oferecer ao prestador uma página onde cancela,
atualiza o meio de pagamento e consulta faturas. É uma capacidade **opcional**:
nem todos os gateways a têm, e a sua ausência é informação de domínio, não erro.
_Avoid_: portal (é o nome do produto Stripe, não do conceito)

**Evento de gateway**:
Uma notificação recebida do gateway, verificada por assinatura e guardada de
forma idempotente antes de qualquer efeito no domínio. Um evento não verificado
não é um evento — é uma tentativa.
_Avoid_: webhook (é o mecanismo de entrega, não o facto), notificação
