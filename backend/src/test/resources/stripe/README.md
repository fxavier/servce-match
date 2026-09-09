# Payloads de eventos Stripe usados nos testes

## ⚠️ Estes ficheiros são PROVISÓRIOS — ainda não são capturas reais

O ADR-0016 é explícito: **um payload de teste que não tenha origem numa captura
de evento real é um defeito de teste.** Os ficheiros nesta pasta foram derivados
do **esquema documentado** da Stripe para a versão `2025-03-31.basil`, não
gravados de eventos reais, porque na altura em que foram escritos não havia
credenciais Stripe disponíveis (`STRIPE_API_KEY` vazia).

Servem para provar a correção do defeito de Basil (ver abaixo) e para fixar a
estrutura. **Não** cumprem o ADR-0016 e têm de ser substituídos.

## Como substituir por capturas reais

1. Conta Stripe em modo de teste; `stripe listen --forward-to localhost:8080/v1/webhooks/payments/stripe`.
2. Concluir um checkout real de subscrição → grava `checkout.session.completed`.
3. Criar um *test clock* e avançá-lo um mês → grava `invoice.payment_succeeded`
   de **renovação** (o caso que estava avariado).
4. Cartão de teste que falha na renovação → grava `invoice.payment_failed`.
5. Cancelar → grava `customer.subscription.updated` (com `cancel_at_period_end`)
   e, no fim do período, `customer.subscription.deleted`.
6. Substituir cada ficheiro pelo corpo exato recebido e apagar este aviso.

Ver ADR-0016 para o porquê das duas suítes (hermética por PR, viva agendada).

## Ficheiros

| Ficheiro | Porque existe |
|---|---|
| `checkout-session-completed.json` | Primeiro ciclo. Único evento que traz `client_reference_id` (a nossa subscrição) e o `customer` — daí ser onde se estabelece a ligação ao gateway. |
| `invoice-payment-succeeded.basil.json` | **Renovação na forma atual.** O identificador da subscrição está em `parent.subscription_details.subscription`. Ler só `subscription` (removido em Basil) fazia com que toda a renovação fosse descartada. |
| `invoice-payment-succeeded.legacy.json` | A mesma renovação na forma anterior a Basil, com `subscription` ao nível de topo. Garante que o adaptador continua correto numa conta fixada numa versão antiga (ADR-0014). |
| `invoice-payment-failed.basil.json` | Falha de pagamento na forma atual — mesma correlação, mesmo modo de falha se lida mal. |
| `customer-subscription-deleted.json` | Cancelamento a montante, no fim do período. |

`sub_test_provider` e `11111111-2222-3333-4444-555555555555` são os
identificadores partilhados entre ficheiros para que os testes possam encadear
os eventos como um ciclo de vida coerente.
