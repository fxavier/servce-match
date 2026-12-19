-- Mercado Moçambique: fase EXPAND (só adiciona e alarga; nada é removido nem
-- apertado). A fase CONTRACT (remoção de colunas, FK em region_code,
-- obrigatoriedade, CHECKs estreitos) é migração posterior, depois de o código deixar de usar as
-- estruturas antigas. ADR-0017 (localização), ADR-0018 (pagamentos), ADR-0019 (MZN).

-- 1. Morada do pedido: província ISO (ADR-0017 D2). address_postal_code e a FK em
--    address_region_code ficam para a fase CONTRACT.
ALTER TABLE service_request
    ADD COLUMN address_province_code VARCHAR(6) REFERENCES province (code) ON DELETE RESTRICT;
CREATE INDEX idx_service_request_address_province_code ON service_request (address_province_code);
ALTER TABLE service_request ALTER COLUMN address_country SET DEFAULT 'MZ';

-- 2. Moeda por omissão: MZN (ADR-0019 D21). Linhas existentes não mudam.
ALTER TABLE proposal          ALTER COLUMN price_currency SET DEFAULT 'MZN';
ALTER TABLE subscription_plan ALTER COLUMN price_currency SET DEFAULT 'MZN';
ALTER TABLE payment           ALTER COLUMN currency       SET DEFAULT 'MZN';

-- 3. Preços dos planos em centavos de MZN (ADR-0019 D7). V15 é imutável: UPDATE aqui.
UPDATE subscription_plan SET price_amount_cents =  50000, price_currency = 'MZN' WHERE code = 'starter';
UPDATE subscription_plan SET price_amount_cents = 120000, price_currency = 'MZN' WHERE code = 'professional';
UPDATE subscription_plan SET price_amount_cents = 250000, price_currency = 'MZN' WHERE code = 'premium';
-- O mínimo de 1000 centavos (ADR-0019 D21) NÃO entra aqui: os testes de integração
-- existentes inserem planos com preço 0 e uma CHECK nova quebraria a build. Fica na
-- fase CONTRACT (chk_subscription_plan_price_min), depois de os testes migrarem.

-- 4. Subscrição: preço acordado, pagador e período de graça (ADR-0018 D5/D8/D13).
ALTER TABLE subscription
    ADD COLUMN agreed_amount_cents BIGINT CHECK (agreed_amount_cents IS NULL OR agreed_amount_cents >= 0),
    ADD COLUMN agreed_currency     CHAR(3),
    ADD COLUMN payer_msisdn        VARCHAR(13) CHECK (payer_msisdn IS NULL OR payer_msisdn ~ '^\+2588[2-7][0-9]{7}$'),
    ADD COLUMN payer_wallet        VARCHAR(6)  CHECK (payer_wallet IS NULL OR payer_wallet IN ('MPESA', 'EMOLA', 'MKESH')),
    ADD COLUMN grace_ends_at       TIMESTAMPTZ,
    ADD CONSTRAINT chk_subscription_agreed_price_pair CHECK ((agreed_amount_cents IS NULL) = (agreed_currency IS NULL)),
    ADD CONSTRAINT chk_subscription_payer_pair CHECK ((payer_msisdn IS NULL) = (payer_wallet IS NULL)),
    -- ADR-0018 D13: escrita só na transição para PAST_DUE; limpa no regresso a ACTIVE.
    ADD CONSTRAINT chk_subscription_grace_only_past_due CHECK (grace_ends_at IS NULL OR status = 'PAST_DUE');

ALTER TABLE subscription ALTER COLUMN gateway SET DEFAULT 'imaliway';
ALTER TABLE subscription DROP CONSTRAINT subscription_gateway_check;
ALTER TABLE subscription
    ADD CONSTRAINT chk_subscription_gateway CHECK (gateway IN ('stripe', 'eupago', 'ifthenpay', 'paypal', 'imaliway'));

-- 5. Pagamento: correlação do push iMaliWay (ADR-0018 D12).
ALTER TABLE payment
    ADD COLUMN transaction_id         CHAR(12) CHECK (transaction_id IS NULL OR transaction_id ~ '^[A-Z0-9]{12}$'),
    ADD COLUMN cycle_paid_from        TIMESTAMPTZ,
    ADD COLUMN expires_at             TIMESTAMPTZ,
    -- ADR-0018 D16: sucesso depois de subscrição terminal fica registado e sinalizado, nunca reativa.
    ADD COLUMN requires_manual_review BOOLEAN NOT NULL DEFAULT false;

CREATE UNIQUE INDEX uq_payment_transaction_id ON payment (transaction_id) WHERE transaction_id IS NOT NULL;

-- No máximo um push vivo por (subscrição, ciclo). cycle_paid_from NULL = primeiro ciclo
-- (o período começa na confirmação). Só linhas com transaction_id (código iMaliWay):
-- as linhas antigas, sem referência, não entram no índice.
CREATE UNIQUE INDEX uq_payment_one_live_push_per_cycle
    ON payment (subscription_id, COALESCE(cycle_paid_from, '-infinity'::timestamptz))
    WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING');
CREATE INDEX idx_payment_live_push_expires_at ON payment (expires_at) WHERE status IN ('SUBMITTING', 'PENDING');

ALTER TABLE payment DROP CONSTRAINT payment_status_check;
ALTER TABLE payment
    ADD CONSTRAINT chk_payment_status CHECK (status IN ('SUBMITTING', 'PENDING', 'SUCCEEDED', 'FAILED', 'EXPIRED', 'REFUNDED'));
ALTER TABLE payment DROP CONSTRAINT payment_gateway_check;
ALTER TABLE payment
    ADD CONSTRAINT chk_payment_gateway CHECK (gateway IN ('stripe', 'eupago', 'ifthenpay', 'paypal', 'imaliway'));
ALTER TABLE payment ALTER COLUMN gateway SET DEFAULT 'imaliway';
-- Relaxar NOT NULL só alarga: o código novo escreve apenas transaction_id.
ALTER TABLE payment ALTER COLUMN gateway_payment_id DROP NOT NULL;

-- 6. Eventos de webhook: gateway novo e correlação da cobrança (ADR-0018 D12).
ALTER TABLE payment_gateway_event DROP CONSTRAINT payment_gateway_event_gateway_check;
ALTER TABLE payment_gateway_event
    ADD CONSTRAINT chk_payment_gateway_event_gateway CHECK (gateway IN ('stripe', 'eupago', 'ifthenpay', 'paypal', 'imaliway'));
ALTER TABLE payment_gateway_event ADD COLUMN transaction_id CHAR(12);
CREATE INDEX idx_payment_gateway_event_transaction_id
    ON payment_gateway_event (transaction_id) WHERE transaction_id IS NOT NULL;

-- 7. NUIT sem leitor nem validação (ADR-0017 D6).
COMMENT ON COLUMN company.tax_id IS 'NUIT (Moçambique, 9 dígitos). Sem leitor nem validação — ADR-0017 D6.';
