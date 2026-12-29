-- Companies no longer pay inside the app (owner, 2026-12-26): they settle with Uziy by contract / bank transfer
-- and the admin approves the campaign once the money is in. A new campaign therefore starts in the moderation
-- queue, and the AWAITING_PAYMENT status is gone.
--
-- campaigns.paid_at and the campaign_payments table are kept as history only; the app no longer reads or writes
-- them.

ALTER TABLE campaigns
    DROP CONSTRAINT IF EXISTS campaigns_status_check;

UPDATE campaigns
   SET status = 'PENDING', updated_at = NOW()
 WHERE status = 'AWAITING_PAYMENT';

ALTER TABLE campaigns
    ADD CONSTRAINT campaigns_status_check
        CHECK (status IN ('PENDING','ACTIVE','PAUSED','COMPLETED','REJECTED'));

-- Anything inserted without an explicit status must still NOT skip moderation.
ALTER TABLE campaigns
    ALTER COLUMN status SET DEFAULT 'PENDING';
