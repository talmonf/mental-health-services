-- Migration 173 (15 Dec 2026)
-- Personal file: special services, hostilities, and long-term care claims.
-- Audit wording approved with the plan on 15.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

CREATE TABLE IF NOT EXISTS care_benefit_claims (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id             UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  created_by_user_id  UUID        REFERENCES users (id) ON DELETE SET NULL,
  kind                TEXT        NOT NULL,
  status              TEXT        NOT NULL DEFAULT 'not_started',
  figure              TEXT        NOT NULL DEFAULT '',
  delivery            TEXT        NOT NULL DEFAULT '',
  temporary           BOOLEAN     NOT NULL DEFAULT false,
  decision_on         DATE,
  valid_until         DATE,
  notes               TEXT        NOT NULL DEFAULT '',
  legacy_rights_id    UUID        REFERENCES care_rights (id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_benefit_claims_kind_valid CHECK (
    kind IN ('disability', 'special_services', 'basket', 'hostility', 'nursing')
  ),
  CONSTRAINT care_benefit_claims_status_valid CHECK (
    status IN (
      'not_started', 'applied', 'waiting_committee', 'committee_held',
      'approved', 'rejected', 'appeal_planned', 'appeal_filed', 'temporary', 'closed'
    )
  ),
  CONSTRAINT care_benefit_claims_delivery_valid CHECK (
    delivery IN ('', 'money', 'services', 'both')
  ),
  CONSTRAINT care_benefit_claims_text_len CHECK (
    char_length(figure) <= 20 AND char_length(notes) <= 2000
  )
);

CREATE INDEX IF NOT EXISTS care_benefit_claims_file_idx
  ON care_benefit_claims (file_id, kind, created_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS care_benefit_claims_legacy_idx
  ON care_benefit_claims (legacy_rights_id)
  WHERE legacy_rights_id IS NOT NULL;

COMMENT ON TABLE care_benefit_claims IS
  'נכות, שירותים מיוחדים, סל שיקום, איבה, וסיעוד in a personal file. figure is a percent.';

ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS claim_id UUID REFERENCES care_benefit_claims (id) ON DELETE CASCADE;

ALTER TABLE care_documents DROP CONSTRAINT IF EXISTS care_documents_one_parent;
ALTER TABLE care_documents ADD CONSTRAINT care_documents_one_parent CHECK (
  (CASE WHEN hospitalization_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN housing_stay_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN disability_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN basket_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN claim_id IS NULL THEN 0 ELSE 1 END) <= 1
);

ALTER TABLE care_committees ADD COLUMN IF NOT EXISTS claim_id UUID REFERENCES care_benefit_claims (id) ON DELETE SET NULL;

ALTER TABLE care_committees DROP CONSTRAINT IF EXISTS care_committees_body_valid;
ALTER TABLE care_committees ADD CONSTRAINT care_committees_body_valid CHECK (
  body IN (
    'btl', 'disability_general', 'hostile_actions',
    'rehab', 'special_services', 'nursing', 'other'
  )
);

CREATE OR REPLACE FUNCTION care_touch_same_file() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  parent_file UUID;
BEGIN
  IF TG_TABLE_NAME = 'care_hospitalization_contacts' THEN
    SELECT file_id INTO parent_file FROM care_hospitalizations WHERE id = NEW.hospitalization_id;
    IF parent_file IS NULL OR NOT EXISTS (
      SELECT 1 FROM care_contacts WHERE id = NEW.contact_id AND file_id = parent_file
    ) THEN
      RAISE EXCEPTION 'contact is not in this file' USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'care_housing_contacts' THEN
    SELECT file_id INTO parent_file FROM care_housing_stays WHERE id = NEW.housing_stay_id;
    IF parent_file IS NULL OR NOT EXISTS (
      SELECT 1 FROM care_contacts WHERE id = NEW.contact_id AND file_id = parent_file
    ) THEN
      RAISE EXCEPTION 'contact is not in this file' USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'care_documents' THEN
    IF NEW.hospitalization_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_hospitalizations WHERE id = NEW.hospitalization_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'hospitalization is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.housing_stay_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_housing_stays WHERE id = NEW.housing_stay_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'housing stay is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.disability_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_disabilities WHERE id = NEW.disability_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'disability record is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.basket_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_baskets WHERE id = NEW.basket_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'basket is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.claim_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_benefit_claims WHERE id = NEW.claim_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'benefit claim is not in this file' USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'care_committees' THEN
    IF NEW.disability_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_disabilities WHERE id = NEW.disability_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'disability record is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.basket_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_baskets WHERE id = NEW.basket_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'basket is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.claim_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_benefit_claims WHERE id = NEW.claim_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'benefit claim is not in this file' USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'care_basket_services' THEN
    IF NOT EXISTS (SELECT 1 FROM care_baskets WHERE id = NEW.basket_id AND file_id = NEW.file_id) THEN
      RAISE EXCEPTION 'basket is not in this file' USING ERRCODE = '23514';
    END IF;
    IF NEW.housing_stay_id IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM care_housing_stays WHERE id = NEW.housing_stay_id AND file_id = NEW.file_id
    ) THEN
      RAISE EXCEPTION 'housing stay is not in this file' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

INSERT INTO care_benefit_claims (
  file_id, created_by_user_id, kind, status, figure, temporary,
  valid_until, notes, legacy_rights_id, created_at, updated_at
)
SELECT
  file_id,
  created_by_user_id,
  CASE WHEN kind = 'special_services' THEN 'special_services' ELSE 'hostility' END,
  status,
  percent_a,
  status = 'temporary',
  valid_until,
  left(btrim(concat_ws(E'\n', NULLIF(btrim(summary), ''), NULLIF(btrim(notes), ''))), 2000),
  id,
  created_at,
  updated_at
FROM care_rights
WHERE kind IN ('special_services', 'hostile_actions')
  AND NOT EXISTS (
    SELECT 1 FROM care_benefit_claims c WHERE c.legacy_rights_id = care_rights.id
  );

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-15-personal-file-benefits',
  DATE '2026-12-15',
  'אישי בראש התפריט, וחמישה סעיפים בזכויות',
  'בתיק האישי, אישי הוא עכשיו הקבוצה הראשונה בתפריט, ופתקים נקרא מחברת. תחת זכויות יש נכות, שירותים מיוחדים (שר״מ), סל שיקום, איבה וסיעוד. הסיכום מציג רק מה שרשום בתיק.',
  'ui',
  '{}',
  '{}',
  '173_personal_file_benefits.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
