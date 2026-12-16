-- Migration 178 (16 Dec 2026)
-- A link without an account can carry the same terms as an invitation:
-- sections, read or write, and a time limit or until it is revoked.
-- Rows a link creates are marked with that link, so the link can edit only those rows.
-- Audit wording approved with the plan on 16.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

ALTER TABLE care_share_links ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'timed';
ALTER TABLE care_share_links ADD COLUMN IF NOT EXISTS can_write BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE care_share_links DROP CONSTRAINT IF EXISTS care_share_links_kind_valid;
ALTER TABLE care_share_links ADD CONSTRAINT care_share_links_kind_valid CHECK (kind IN ('timed', 'proxy'));

ALTER TABLE care_share_links ALTER COLUMN expires_at DROP NOT NULL;

ALTER TABLE care_share_links DROP CONSTRAINT IF EXISTS care_share_links_expiry_matches_kind;
ALTER TABLE care_share_links ADD CONSTRAINT care_share_links_expiry_matches_kind CHECK (
  (kind = 'proxy' AND expires_at IS NULL)
  OR (kind = 'timed' AND expires_at IS NOT NULL)
);

DO $$
DECLARE
  t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'care_contacts',
    'care_encounters',
    'care_lab_panels',
    'care_lab_results',
    'care_documents',
    'care_medications',
    'care_notes',
    'care_profile',
    'care_hmo_history',
    'care_family',
    'care_diagnoses',
    'care_therapy',
    'care_activities',
    'care_rights',
    'care_committees',
    'care_intake',
    'care_hospitalizations',
    'care_housing_stays',
    'care_disabilities',
    'care_baskets',
    'care_basket_services',
    'care_benefit_claims'
  ]
  LOOP
    EXECUTE format(
      'ALTER TABLE %I ADD COLUMN IF NOT EXISTS created_by_link_id UUID REFERENCES care_share_links (id) ON DELETE SET NULL',
      t
    );
  END LOOP;
END $$;

CREATE OR REPLACE FUNCTION care_stamp_link_author() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  raw TEXT;
BEGIN
  IF NEW.created_by_link_id IS NULL THEN
    raw := current_setting('app.link_id', true);
    IF raw IS NOT NULL AND btrim(raw) <> '' THEN
      NEW.created_by_link_id := raw::uuid;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DO $$
DECLARE
  t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'care_contacts',
    'care_encounters',
    'care_lab_panels',
    'care_lab_results',
    'care_documents',
    'care_medications',
    'care_notes',
    'care_profile',
    'care_hmo_history',
    'care_family',
    'care_diagnoses',
    'care_therapy',
    'care_activities',
    'care_rights',
    'care_committees',
    'care_intake',
    'care_hospitalizations',
    'care_housing_stays',
    'care_disabilities',
    'care_baskets',
    'care_basket_services',
    'care_benefit_claims'
  ]
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS care_stamp_link_author ON %I', t);
    EXECUTE format(
      'CREATE TRIGGER care_stamp_link_author BEFORE INSERT ON %I FOR EACH ROW EXECUTE FUNCTION care_stamp_link_author()',
      t
    );
  END LOOP;
END $$;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-16-sharing-one-form',
  DATE '2026-12-16',
  'שיתוף התיק במסך אחד',
  'במסך השיתוף רואים למעלה מי רואה את התיק, בטבלה, עם כפתור להוספת הרשאה. הזמנה לאדם רשום וקישור לאדם בלי חשבון נמצאים באותו טופס: אותם סעיפים, קריאה או כתיבה, ולמשך זמן או עד ביטול. בדף הפרטיות, קישור בלי חשבון יכול להימשך גם 90 יום או עד ביטול, ויכול לאפשר הוספה ועריכה.',
  'ui',
  '{}',
  '{}',
  '178_care_share_same_terms.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
