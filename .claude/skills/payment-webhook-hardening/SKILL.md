---
name: payment-webhook-hardening
description: Como receber e processar webhooks de gateways de pagamento no ServiMatch de forma segura — verificação de assinatura, idempotência com garantia de base de dados, reentregas e desordem, reconciliação e especificidades do push por carteira móvel (iMaliWay: M-Pesa, e-Mola, mKesh, iMali). Usa ao integrar o iMaliWay ou qualquer gateway.
---

# Webhooks de pagamento

Um webhook é um endpoint público que altera estado com impacto financeiro.
Trata-o com o cuidado correspondente.

## Sequência obrigatória

1. **Ler o corpo em bruto.** A assinatura é calculada sobre os bytes exatos; se
   o framework desserializar e re-serializar antes, a verificação falha ou, pior,
   passa a validar outra coisa.
2. **Verificar a assinatura** com o segredo do gateway, em comparação de tempo
   constante, **e o *timestamp*** quando o gateway o assina (iMaliWay: HMAC-SHA256
   sobre `timestamp + "." + corpo`; rejeitar acima de 5 minutos). Falha →
   `401`/`400` e fim. Nada chega ao domínio.
3. **Persistir o evento em bruto** com UNIQUE em `(gateway, raw_event_id)`.
   Violação da constraint → já processado → responde `200` e termina. A
   idempotência tem de estar na **base de dados**: verificação só em memória não
   sobrevive a duas instâncias a receber a mesma reentrega em simultâneo.
4. **Responder depressa** (`2xx`) e processar de forma assíncrona. Gateways têm
   timeouts curtos e reenviam o que consideram falhado; processar em linha
   transforma lentidão em duplicação.
5. **Aplicar ao domínio** com transição de estado explícita e validada.

## Reentregas e desordem

Todos os gateways reenviam. Alguns entregam fora de ordem (um `payment.failed`
depois de um `payment.succeeded` mais recente). Compara *timestamp*/versão do
evento com o estado atual e **ignora o que é mais antigo** em vez de o aplicar —
regredir uma subscrição ativa para falhada por causa de um evento atrasado é uma
falha visível para o cliente.

## Especificidades do mercado moçambicano (ADR-0018)

- **Push USSD por carteira móvel**: a confirmação é assíncrona e depende de o
  pagador aprovar no telemóvel; há expiração (TTL configurável, omissão 15 min) e
  há rejeição. A cobrança pendente é um estado real do domínio, com expiração.
- **Não há débito recorrente**: cada ciclo é um push novo, conduzido por nós.
  Modelar a carteira móvel como se fosse cartão com renovação automática é o erro
  estrutural mais provável deste módulo.
- **A referência é nossa**: `partner_transaction_id` (12 alfanuméricos) gravado
  **antes** do pedido; `406` (referência repetida) resolve-se por `status(ref)`,
  nunca gerando outra. No máximo um push vivo por (subscrição, ciclo).
- **Nome do evento** aparece em duas grafias na documentação
  (`PAYMENT.SUCCESS` / `payment.success`): ler de forma tolerante.
- **Fixtures**: até haver capturas do sandbox, os exemplos documentados servem a
  suíte hermética, marcados como "documentados, não capturados"; não autorizam
  produção (ADR-0016).

## Reconciliação

Webhooks perdem-se — por indisponibilidade, deploy, bug ou expiração de
tentativas do gateway. Um job periódico compara o estado local com o do gateway e
corrige divergências, registando cada correção.

Não é um extra: é a única garantia de que um cliente que pagou fica ativo mesmo
quando a entrega falhou. Sem ela, o sistema depende de um canal *best-effort*
para uma operação financeira.

## Segurança do endpoint

Público no contrato (`security: []`) porque autentica pela assinatura. Portanto:
limita o tamanho do corpo, rejeita cedo, aplica *rate limiting*, e nunca devolvas
detalhe de erro que ajude a sondar o formato esperado.

## Testes obrigatórios

Assinatura inválida rejeitada; evento duplicado sem efeito; eventos fora de
ordem; pagamento falhado → `PAST_DUE`; reconciliação corrige divergência
introduzida artificialmente; corpo malformado não gera 500.

## Referências

- iMaliWay — API e webhooks: https://imaliway.co.mz/doc2/doc.html
- RFC 2104 (HMAC): https://www.rfc-editor.org/rfc/rfc2104
