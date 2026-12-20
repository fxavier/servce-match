# ADR-0016: Testes de gateway com payloads capturados, e verificação periódica contra o fornecedor real

- **Estado:** Aceite
- **Data:** 2026-09-09
- **Decisores:** Equipa ServiMatch
- **Relacionado:** ADR-0007, ADR-0014

## Contexto e Problema

O adaptador Stripe tinha um defeito que tornava **todas as renovações
silenciosamente ignoradas** (ADR-0014) e a suíte de testes estava verde. A razão
não é falta de testes: `StripePaymentGatewayTest` cobre `startCheckout`,
`parseEvent` e a verificação de assinatura.

A razão é que o *stub* HTTP e o código sob teste **partilham a mesma suposição
errada**. O payload do *stub* foi escrito à mão, a partir do modelo mental de
quem escreveu o adaptador. Quando a Stripe mudou a forma do objeto `Invoice`, o
adaptador ficou errado e o *stub* continuou a devolver a forma antiga — pelo que
o teste não podia falhar pela razão que interessava.

Um teste cujas *fixtures* codificam a mesma suposição que o código não testa a
integração: testa a consistência interna de uma crença.

Isto não é específico da Stripe. Aplica-se a Eupago, IfthenPay e a qualquer
fornecedor cujo formato de payload não esteja sob o nosso controlo.

## Fatores de Decisão

- Um teste tem de poder falhar quando a realidade externa muda.
- A CI de cada PR tem de ser rápida, determinística e não depender de rede nem
  de segredos de terceiros.
- Contas de teste partilhadas colidem entre execuções paralelas.
- CLAUDE.md §5: nada é feito sem teste automatizado no caminho principal e num
  caso de erro.

## Opções Consideradas

1. **Manter *stubs* escritos à mão**, corrigindo a forma atual.
2. **Stripe real em cada PR**, com *test clocks*.
3. **Apenas *fixtures* capturadas**, sem verificação viva.
4. ***Fixtures* capturadas + verificação viva periódica.**

## Decisão

**Opção 4.** Duas suítes, com cadências e perguntas diferentes:

### Suíte hermética (cada PR)

*Fixtures* em `src/test/resources/<gateway>/` que são **capturas de eventos
reais**, não JSON escrito à mão. Obtêm-se conduzindo o fluxo real em modo de
teste (incluindo *test clocks*, para forçar renovação, falha de pagamento e
cancelamento sem esperar um mês) e gravando os corpos exatos dos webhooks.

Responde a: *"o meu código trata corretamente os payloads do fornecedor?"*
Rápida, offline, determinística, sem segredos.

**Regra:** um payload de teste que não tenha origem numa captura é um defeito de
teste. Não se escreve à mão o que o fornecedor pode dizer-nos.

### Suíte viva (agendada, e a pedido — nunca em PR)

Repete o ciclo completo contra a conta de teste real do fornecedor e **falha
quando a forma capturada diverge da atual**.

Responde a: *"aquilo continua a ser o que o fornecedor envia?"* — pergunta
distinta da anterior, e que só um terceiro pode responder.

É também o único mecanismo que protege **configuração remota vinculativa**
(ADR-0015 D3: cancelamento no fim do período; a página de autosserviço estar
ativa). Configuração de *dashboard* não aparece em revisão de código e falha em
silêncio.

## Consequências

**Positivas**

- As *fixtures* passam a codificar realidade observada, não suposições.
- A CI de PR mantém-se rápida e sem segredos de terceiros.
- A divergência de formato passa a ter um detetor, com dono e cadência.
- O mesmo padrão serve os restantes gateways.

**Negativas / Custos**

- Capturar exige conduzir o fluxo real uma vez por cenário — trabalho manual
  inicial por gateway.
- A suíte viva precisa de credenciais de teste e de uma conta que não colida com
  uso manual; falhas suas são ruído se ninguém as observar, pelo que precisa de
  dono.
- *Fixtures* capturadas envelhecem entre capturas; a suíte viva é o que impede
  que envelheçam sem que ninguém saiba.

## Ligações

- Stripe *test clocks*: https://docs.stripe.com/billing/testing/test-clocks
- Stripe CLI (`stripe listen`, `stripe trigger`): https://docs.stripe.com/cli
