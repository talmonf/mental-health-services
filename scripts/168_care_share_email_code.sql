-- Migration 168 (8 Dec 2026)
-- A read-only link without an account opens only after a code sent to a named email.
-- Existing links have no address, so they are revoked.
-- Audit wording approved with the plan on 08.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

ALTER TABLE care_share_links ADD COLUMN IF NOT EXISTS recipient_email TEXT;

UPDATE care_share_links
   SET revoked_at = now()
 WHERE recipient_email IS NULL
   AND revoked_at IS NULL;

ALTER TABLE care_share_links DROP CONSTRAINT IF EXISTS care_share_links_recipient_email_chk;
ALTER TABLE care_share_links ADD CONSTRAINT care_share_links_recipient_email_chk CHECK (
  recipient_email IS NULL
  OR (
    recipient_email = lower(btrim(recipient_email))
    AND char_length(recipient_email) BETWEEN 3 AND 320
    AND recipient_email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  )
);

ALTER TABLE care_share_links DROP CONSTRAINT IF EXISTS care_share_links_open_has_email_chk;
ALTER TABLE care_share_links ADD CONSTRAINT care_share_links_open_has_email_chk CHECK (
  revoked_at IS NOT NULL OR recipient_email IS NOT NULL
);

COMMENT ON COLUMN care_share_links.recipient_email IS
  'Address that receives the one-time code. The link URL is not sent to this address.';

CREATE TABLE IF NOT EXISTS care_share_otps (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  link_id      UUID        NOT NULL REFERENCES care_share_links (id) ON DELETE CASCADE,
  code_hash    TEXT        NOT NULL,
  expires_at   TIMESTAMPTZ NOT NULL,
  consumed_at  TIMESTAMPTZ,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS care_share_otps_link_idx
  ON care_share_otps (link_id, created_at DESC);

COMMENT ON TABLE care_share_otps IS
  'Hashed one-time codes for a read-only share link. Plain codes are not stored.';

ALTER TABLE email_outbox DROP CONSTRAINT IF EXISTS email_outbox_kind_valid;
ALTER TABLE email_outbox ADD CONSTRAINT email_outbox_kind_valid
  CHECK (kind IN (
    'confirm', 'immediate', 'weekly', 'question_admin',
    'care_otp', 'care_grant_invite', 'care_grant_accepted', 'care_grant_revoked',
    'care_committee_reminder', 'care_share_otp',
    'register_admin',
    'reset'
  ));

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-08-care-share-email-code',
  DATE '2026-12-08',
  'קוד במייל לפני צפייה בקישור',
  'קישור לקריאה בתיק בלי חשבון נפתח רק אחרי קוד בן 6 ספרות שנשלח לאימייל שציינתם. הקישור לבדו לא מציג את התיק. קישורים שנוצרו קודם, בלי אימייל, בוטלו.',
  'ui',
  '{}',
  '{}',
  '168_care_share_email_code.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
