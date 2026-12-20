-- Superficie administrativa de revisao manual de pagamentos (issue #22, ADR-0018 D16).
-- Ate aqui payment.requires_manual_review era um sinalizador sem motivo nem saida:
-- operações via o pagamento marcado mas nada registava porque foi marcado nem quem o tratou.
-- Esta migração acrescenta o motivo (escrito por quem marca) e a resolução (escrita uma
-- única vez pelo administrador). Resolver NÃO altera a subscrição: só regista o desfecho.
--
-- Expand-only, zero downtime: 5 colunas nullable sem DEFAULT (só catálogo, sem reescrita
-- da tabela) + CHECKs + 1 índice. O código antigo ignora as colunas; nenhuma é lida
-- por ele. review_reason fica NULL nas linhas já marcadas antes desta migração (o contrato
-- tolera null) e não há backfill: o motivo histórico não é recuperável com fiabilidade.
--
-- review_reason  : enum do contrato PaymentReviewReason (valores novos exigem migração nova).
-- review_outcome : enum do contrato PaymentReviewOutcome.
-- reviewed_by    : `sub` do JWT do administrador (UUID do Keycloak, ADR-0002), nunca o email.
--                  TEXT, nao UUID, para nao acoplar o schema ao formato do IdP.
-- reviewed_at    : instante da resolução, em UTC.
-- review_note    : justificação obrigatória na resolução, máx. 2000 (como o contrato). Sem PII.
--
-- CHECKs sem NOT VALID + VALIDATE: todas as colunas são novas e NULL, logo toda a linha
-- existente satisfaz os CHECKs (os de enum passam por NULL; o de consistência vê quatro NULL).
-- O ADD CONSTRAINT faz uma varredura única da tabela sob ACCESS EXCLUSIVE, curta porque
-- payment está no início de vida. NOT VALID só compensa em tabelas grandes com dados a validar.
ALTER TABLE payment
    ADD COLUMN review_reason  TEXT,
    ADD COLUMN review_outcome TEXT,
    ADD COLUMN reviewed_by    TEXT,
    ADD COLUMN reviewed_at    TIMESTAMPTZ,
    ADD COLUMN review_note    TEXT;

ALTER TABLE payment
    ADD CONSTRAINT payment_review_reason_check
        CHECK (review_reason IS NULL OR review_reason IN
               ('AMOUNT_MISMATCH', 'DUPLICATE_PAYMENT', 'PAID_AFTER_TERMINAL',
                'CYCLE_MISMATCH', 'SUBSCRIPTION_DELETED', 'STUCK_LIVE_PUSH')),
    ADD CONSTRAINT payment_review_outcome_check
        CHECK (review_outcome IS NULL OR review_outcome IN ('REFUNDED_EXTERNALLY', 'NO_ACTION_NEEDED')),
    ADD CONSTRAINT payment_review_note_length_check
        CHECK (review_note IS NULL OR char_length(review_note) <= 2000),
    -- Resolução atómica: os quatro campos juntos ou nenhum (nota obrigatória e não vazia),
    -- e só um pagamento marcado para revisão pode ter sido resolvido.
    ADD CONSTRAINT payment_review_resolution_consistency_check
        CHECK (
            (review_outcome IS NULL AND reviewed_by IS NULL AND reviewed_at IS NULL AND review_note IS NULL)
            OR
            (review_outcome IS NOT NULL AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL
             AND review_note IS NOT NULL AND char_length(btrim(review_note)) >= 1
             AND requires_manual_review = true)
        );

-- Lista administrativa (listAdminPayments?requiresManualReview=true): linhas sinalizadas,
-- mais recentes primeiro, cursor por keyset (created_at, id) -- a mesma ordem
-- "created_at DESC, id DESC" das outras listas paginadas (RequestRepository, ConversationRepository).
-- Parcial: só indexa as sinalizadas (a minoria, resolvidas incluídas, pois a vista também as
-- mostra) e serve o keyset "(created_at, id) < (:c, :i) ORDER BY created_at DESC, id DESC LIMIT n"
-- sem ordenação. Sem o índice, cada página varria a tabela inteira.
--
-- CREATE INDEX simples e nao CONCURRENTLY, pelo mesmo motivo do cabeçalho da V26 (lock
-- transaccional do Flyway bloqueia o CONCURRENTLY). Custo: SHARE lock em payment durante a
-- construção, subsegundo com a tabela pequena. Se crescer antes de correr num ambiente, criar
-- à mão com CONCURRENTLY (mesmo nome): IF NOT EXISTS torna isto no-op.
-- Reversao: DROP INDEX idx_payment_manual_review_created_at;
--           ALTER TABLE payment DROP CONSTRAINT payment_review_resolution_consistency_check, ... e DROP COLUMN
--           (só numa release posterior a deixar de usar as colunas).
CREATE INDEX IF NOT EXISTS idx_payment_manual_review_created_at
    ON payment (created_at DESC, id DESC)
    WHERE requires_manual_review;
