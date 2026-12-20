-- Mozambique market, CONTRACT phase (ADR-0017 D1, ADR-0018 D3, ADR-0019 D9).
-- Destructive DDL, justified: no deployed release and no production data exist
-- (ledger: only dev seed); the code stopped using these structures in earlier commits
-- of this same run, and V24 already moved the seed off them. Reversal: none needed
-- (dev databases are recreated with `down -v`); a restore would re-run V1-V24.
-- After this migration every schema change is additive again (ADR-0008).

-- 1. Backfill the agreed price from the plan (ADR-0018 D8).
UPDATE subscription s
   SET agreed_amount_cents = p.price_amount_cents,
       agreed_currency     = p.price_currency
  FROM subscription_plan p
 WHERE p.id = s.plan_id
   AND (s.agreed_amount_cents IS NULL OR s.agreed_currency IS NULL);

-- 2. Districts: postal code leaves, region codes become foreign keys (ADR-0017 D2).
--    Both region_code columns are already indexed (V7, V4).
ALTER TABLE service_request
    DROP COLUMN address_postal_code,
    ADD CONSTRAINT fk_service_request_address_region_code
        FOREIGN KEY (address_region_code) REFERENCES district (code) ON DELETE RESTRICT;
ALTER TABLE provider_service_area
    ADD CONSTRAINT fk_provider_service_area_region_code
        FOREIGN KEY (region_code) REFERENCES district (code) ON DELETE RESTRICT;

-- 3. Subscription: Stripe-era columns out, agreed price mandatory.
ALTER TABLE subscription
    DROP CONSTRAINT chk_subscription_gateway,
    DROP COLUMN gateway,
    DROP COLUMN gateway_customer_id,
    DROP COLUMN gateway_subscription_id;
-- The agreed price is mandatory (ADR-0018 D8, addendum 2 G6 H2): billing dropped its legacy
-- plan-price fallback, every writer sets both columns and the backfill in step 1 closed
-- existing rows. SET NOT NULL fails loudly if a NULL survived.
ALTER TABLE subscription
    ALTER COLUMN agreed_amount_cents SET NOT NULL,
    ALTER COLUMN agreed_currency SET NOT NULL;
-- EXPIRED leaves the subscription status set (ADR-0018 D29 amended). main's old
-- DefaultSubscriptionLifecycle.expire and SubscriptionPeriodEndJob did write it, so a
-- database migrated from main may hold such rows. EXPIRED was the old end state with no
-- further attempt; CANCELLED is now the only terminal state. This data change is deliberate.
UPDATE subscription SET status = 'CANCELLED' WHERE status = 'EXPIRED';
-- V11 declared the CHECK inline, hence the generated name subscription_status_check.
ALTER TABLE subscription
    DROP CONSTRAINT subscription_status_check,
    ADD CONSTRAINT subscription_status_check
        CHECK (status IN ('PENDING', 'ACTIVE', 'PAST_DUE', 'CANCELLED'));

-- 4. Payment: the iMaliWay transaction_id is the only correlation key.
DROP INDEX uq_payment_gateway_payment_id;
ALTER TABLE payment
    DROP CONSTRAINT chk_payment_gateway,
    DROP COLUMN gateway,
    DROP COLUMN gateway_payment_id,
    ALTER COLUMN transaction_id SET NOT NULL;

-- 5. Raw events keep the gateway column (part of UNIQUE (gateway, raw_event_id));
--    widening this one CHECK is how a second gateway is added.
ALTER TABLE payment_gateway_event
    DROP CONSTRAINT chk_payment_gateway_event_gateway,
    ADD CONSTRAINT chk_payment_gateway_event_gateway CHECK (gateway IN ('imaliway'));

-- 6. Minimum plan price: 10 MT = 1000 centavos (ADR-0019 D9, ledger D21).
ALTER TABLE subscription_plan
    ADD CONSTRAINT chk_subscription_plan_price_min CHECK (price_amount_cents >= 1000);
