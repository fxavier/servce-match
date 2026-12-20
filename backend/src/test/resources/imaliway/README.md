# Fixtures do iMaliWay — documentadas, não capturadas

Os ficheiros desta pasta são **exemplos transcritos de
https://imaliway.co.mz/doc2/doc.html (lida em 2026-12-19)**. **Não foram
capturados do sandbox** da Paytek: ainda não há credenciais de sandbox.

Isto é a exceção temporária e delimitada do ADR-0018 ao ADR-0016. Enquanto for
assim, a suíte hermética testa a *nossa leitura da documentação*, que é exatamente
o risco que o ADR-0016 descreve (o teste e o código partilham a mesma suposição).
Por isso estas fixtures **não autorizam ativar o iMaliWay em produção**: a
ativação exige substituí-las por capturas do sandbox e uma execução da suíte viva.

| Ficheiro | Origem |
|---|---|
| `push-response-pending.json` | Resposta 200 de `POST /payments` (exemplo da documentação) |
| `status-pending.json` | Resposta de `GET /payments/status` (exemplo da documentação) |
| `webhook-payment-success.json` | Corpo de webhook (exemplo da documentação, **sem** `partner_transaction_id`) |
| `webhook-payment-success-with-reference.json` | O mesmo, **com** `data.partner_transaction_id` — variante nossa, não documentada (`TODO-PAYTEK`) |

Todos os números de telefone e referências são fictícios.
