-- A survey can reward the viewer with a voucher (a numbered ticket) next to money or instead of it
-- (owner, 2026-12-26). One voucher per completed survey; the company checks the number and marks it used.

ALTER TABLE campaigns
    ADD COLUMN reward_kind VARCHAR(20) NOT NULL DEFAULT 'MONEY'
        CONSTRAINT campaigns_reward_kind_check CHECK (reward_kind IN ('MONEY', 'MONEY_AND_VOUCHER', 'VOUCHER')),
    ADD COLUMN voucher_title       VARCHAR(80),
    ADD COLUMN voucher_terms       VARCHAR(300),
    ADD COLUMN voucher_valid_until DATE,
    -- Vouchers not handed out yet; counted down in the same conditional UPDATE as the budget.
    ADD COLUMN vouchers_left       INT CONSTRAINT campaigns_vouchers_left_check CHECK (vouchers_left >= 0),
    ADD CONSTRAINT campaigns_voucher_offer_check CHECK (
        CASE WHEN reward_kind = 'MONEY'
             THEN voucher_title IS NULL AND voucher_terms IS NULL AND voucher_valid_until IS NULL
                  AND vouchers_left IS NULL
             ELSE voucher_title IS NOT NULL AND voucher_valid_until IS NOT NULL AND vouchers_left IS NOT NULL
        END);

-- V1 required every price to be positive. A voucher-only campaign moves no money inside the app at all.
ALTER TABLE campaigns
    DROP CONSTRAINT campaigns_total_budget_check,
    DROP CONSTRAINT campaigns_cost_per_view_check,
    DROP CONSTRAINT campaigns_reward_per_user_check,
    DROP CONSTRAINT reward_lt_cost,
    ADD CONSTRAINT campaigns_prices_check CHECK (
        CASE WHEN reward_kind = 'VOUCHER'
             THEN total_budget = 0 AND remaining_budget = 0 AND cost_per_view = 0 AND reward_per_user = 0
             ELSE total_budget > 0 AND cost_per_view > 0 AND reward_per_user > 0
                  AND reward_per_user < cost_per_view
        END);

CREATE TABLE vouchers (
    id          BIGSERIAL   PRIMARY KEY,
    campaign_id BIGINT      NOT NULL REFERENCES campaigns(id) ON DELETE CASCADE,
    user_id     BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    -- Digits only; shown as "UZ 1234 5678".
    code        VARCHAR(8)  NOT NULL UNIQUE CHECK (code ~ '^[0-9]{8}$'),
    issued_at   TIMESTAMPTZ NOT NULL,
    used_at     TIMESTAMPTZ,
    UNIQUE (user_id, campaign_id)
);

CREATE INDEX idx_vouchers_campaign ON vouchers(campaign_id);
