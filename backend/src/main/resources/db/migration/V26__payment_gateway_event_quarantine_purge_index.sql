-- Purga diária de webhooks em quarentena (issue #38).
-- JdbcPaymentGatewayEventRepository.deleteQuarantinedBefore filtra
--   signature_verified = false AND raw_event_id LIKE 'quarantine:%' AND received_at < :cutoff
-- em lotes (id IN (SELECT id ... LIMIT n)). Sem índice, cada execução varria a
-- tabela inteira, incluindo os eventos verificados, que nunca são apagados.
--
-- Índice parcial só por signature_verified = false: contém apenas as linhas não
-- verificadas (a minoria, e as únicas apagáveis) e ordena-as por received_at, pelo
-- que o corte "received_at < :cutoff" é um range scan. O LIKE fica FORA do
-- predicado: sobre um conjunto já pequeno é um filtro barato, e deixá-lo fora
-- mantém o índice utilizável por qualquer outra consulta sobre eventos não
-- verificados (p.ex. auditoria de assinaturas falhadas) e independente do prefixo.
--
-- Expand-only. CREATE INDEX simples e nao CONCURRENTLY, de proposito: com o Flyway
-- 10+/PostgreSQL a ligacao principal mantem uma transacao aberta (lock consultivo
-- transaccional, "idle in transaction" em pg_stat_activity) durante todo o migrate,
-- e o CONCURRENTLY espera por essa transacao (virtualxid) -> bloqueio permanente,
-- reproduzido em Testcontainers mesmo com executeInTransaction=false. Evita-lo exige
-- desligar o lock transaccional (spring.flyway.postgresql.transactional-lock=false),
-- o que e config de backend-platform e de todos os Flyway dos testes, fora deste ambito.
-- Custo aceite: o SHARE lock bloqueia escritas em payment_gateway_event durante a
-- construcao; a tabela esta no inicio de vida (mercado MZ recente), pelo que e
-- subsegundo. Se a tabela crescer antes de esta migracao correr num ambiente, criar o
-- indice a mao com CONCURRENTLY (mesmo nome) antes: IF NOT EXISTS torna isto no-op.
-- Reversao: DROP INDEX idx_payment_gateway_event_unverified_received_at;
CREATE INDEX IF NOT EXISTS idx_payment_gateway_event_unverified_received_at
    ON payment_gateway_event (received_at)
    WHERE signature_verified = false;
