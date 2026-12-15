-- Migration 174 (15 Dec 2026)
-- Personal file: one form for all five benefit sections.
-- Copies existing disability and basket rows into that form.
-- Register as [ ] in database_updates_master.sql; do not mark [x].
-- Run 173 first if it is still unchecked.

BEGIN;

ALTER TABLE care_benefit_claims DROP CONSTRAINT IF EXISTS care_benefit_claims_kind_valid;
ALTER TABLE care_benefit_claims ADD CONSTRAINT care_benefit_claims_kind_valid CHECK (
  kind IN ('disability', 'special_services', 'basket', 'hostility', 'nursing')
);

ALTER TABLE care_benefit_claims DROP CONSTRAINT IF EXISTS care_benefit_claims_delivery_kind;
ALTER TABLE care_benefit_claims DROP CONSTRAINT IF EXISTS care_benefit_claims_nursing_level;

ALTER TABLE care_benefit_claims ADD COLUMN IF NOT EXISTS legacy_disability_id UUID REFERENCES care_disabilities (id) ON DELETE SET NULL;
ALTER TABLE care_benefit_claims ADD COLUMN IF NOT EXISTS legacy_basket_id UUID REFERENCES care_baskets (id) ON DELETE SET NULL;

CREATE UNIQUE INDEX IF NOT EXISTS care_benefit_claims_legacy_disability_idx
  ON care_benefit_claims (legacy_disability_id)
  WHERE legacy_disability_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS care_benefit_claims_legacy_basket_idx
  ON care_benefit_claims (legacy_basket_id)
  WHERE legacy_basket_id IS NOT NULL;

UPDATE care_benefit_claims
SET notes = left(btrim(concat_ws(E'\n',
      NULLIF(btrim(notes), ''),
      CASE delivery
        WHEN 'money' THEN 'כסף'
        WHEN 'services' THEN 'שירותים'
        WHEN 'both' THEN 'כסף ושירותים'
        ELSE NULL
      END
    )), 2000),
    delivery = ''
WHERE kind = 'nursing' AND delivery <> '';

INSERT INTO care_benefit_claims (
  file_id, created_by_user_id, kind, status, figure, temporary,
  decision_on, valid_until, notes, legacy_disability_id, created_at, updated_at
)
SELECT
  d.file_id,
  d.created_by_user_id,
  'disability',
  CASE
    WHEN d.temporary THEN 'temporary'
    WHEN btrim(d.mental_percent) <> '' OR btrim(d.general_percent) <> ''
      OR btrim(d.incapacity_percent) <> '' OR d.decision_on IS NOT NULL THEN 'approved'
    ELSE 'not_started'
  END,
  CASE
    WHEN btrim(d.mental_percent) <> '' THEN d.mental_percent
    WHEN btrim(d.general_percent) <> '' THEN d.general_percent
    ELSE d.incapacity_percent
  END,
  d.temporary,
  d.decision_on,
  d.valid_until,
  left(btrim(concat_ws(E'\n',
    NULLIF(btrim(d.notes), ''),
    CASE d.body
      WHEN 'personal_track' THEN 'מסלול אישי'
      WHEN 'mod' THEN 'משרד הביטחון'
      WHEN 'other' THEN 'אחר'
      ELSE NULL
    END,
    CASE
      WHEN btrim(d.general_percent) <> '' AND btrim(d.mental_percent) <> ''
        THEN 'נכות כללית ' || d.general_percent || '%'
      ELSE NULL
    END,
    CASE
      WHEN btrim(d.incapacity_percent) <> ''
        AND (btrim(d.mental_percent) <> '' OR btrim(d.general_percent) <> '')
        THEN 'אי־כושר ' || d.incapacity_percent || '%'
      ELSE NULL
    END
  )), 2000),
  d.id,
  d.created_at,
  d.updated_at
FROM care_disabilities d
WHERE NOT EXISTS (
  SELECT 1 FROM care_benefit_claims c WHERE c.legacy_disability_id = d.id
);

INSERT INTO care_benefit_claims (
  file_id, created_by_user_id, kind, status, figure, temporary,
  decision_on, valid_until, notes, legacy_basket_id, created_at, updated_at
)
SELECT
  b.file_id,
  b.created_by_user_id,
  'basket',
  b.status,
  '',
  b.status = 'temporary',
  b.decision_on,
  b.valid_until,
  left(btrim(concat_ws(E'\n',
    NULLIF(btrim(b.notes), ''),
    (
      SELECT string_agg(
        concat_ws(' · ',
          CASE s.service_type
            WHEN 'housing' THEN 'דיור'
            WHEN 'employment' THEN 'תעסוקה'
            WHEN 'education' THEN 'השכלה'
            WHEN 'leisure' THEN 'פנאי וחברה'
            WHEN 'mentoring' THEN 'חונכות'
            WHEN 'support' THEN 'סומכות'
            WHEN 'coordination' THEN 'תיאום טיפול'
            ELSE 'אחר'
          END,
          CASE s.status
            WHEN 'past' THEN 'עבר'
            WHEN 'current' THEN 'נוכחי'
            WHEN 'waiting' THEN 'רשימת המתנה'
            ELSE s.status
          END,
          NULLIF(btrim(COALESCE(NULLIF(f.name_he, ''), s.free_name)), '')
        ),
        E'\n' ORDER BY s.created_at
      )
      FROM care_basket_services s
      LEFT JOIN care_facilities f ON f.id = s.facility_id
      WHERE s.basket_id = b.id
    )
  )), 2000),
  b.id,
  b.created_at,
  b.updated_at
FROM care_baskets b
WHERE NOT EXISTS (
  SELECT 1 FROM care_benefit_claims c WHERE c.legacy_basket_id = b.id
);

UPDATE care_documents d
SET claim_id = c.id,
    disability_id = NULL
FROM care_benefit_claims c
WHERE d.disability_id = c.legacy_disability_id
  AND d.claim_id IS NULL;

UPDATE care_documents d
SET claim_id = c.id,
    basket_id = NULL
FROM care_benefit_claims c
WHERE d.basket_id = c.legacy_basket_id
  AND d.claim_id IS NULL;

UPDATE care_committees t
SET claim_id = c.id,
    disability_id = NULL
FROM care_benefit_claims c
WHERE t.disability_id = c.legacy_disability_id
  AND t.claim_id IS NULL;

UPDATE care_committees t
SET claim_id = c.id,
    basket_id = NULL
FROM care_benefit_claims c
WHERE t.basket_id = c.legacy_basket_id
  AND t.claim_id IS NULL;

COMMIT;
