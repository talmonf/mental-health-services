-- Migration 169 (8 Dec 2026)
-- Personal file: summary, hospitalizations, housing, disability and rehabilitation basket.
-- Facility names are a shared catalog. A name a person types is a suggestion until an admin attaches it.
-- Audit wording approved with the plan on 08.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

CREATE TABLE IF NOT EXISTS care_facilities (
  id                 UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  kind               TEXT        NOT NULL,
  housing_type       TEXT        NOT NULL DEFAULT '',
  alternative_type   TEXT        NOT NULL DEFAULT '',
  name_he            TEXT        NOT NULL,
  name_en            TEXT        NOT NULL DEFAULT '',
  region             TEXT        NOT NULL DEFAULT '',
  address            TEXT        NOT NULL DEFAULT '',
  phone              TEXT        NOT NULL DEFAULT '',
  notes              TEXT        NOT NULL DEFAULT '',
  directory_row      INT,
  active             BOOLEAN     NOT NULL DEFAULT true,
  seed_key           TEXT        GENERATED ALWAYS AS (
    kind || '|' || name_he || '|' || COALESCE(directory_row::text, '') || '|' || address
  ) STORED,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT care_facilities_seed_key UNIQUE (seed_key),

  CONSTRAINT care_facilities_kind_valid CHECK (
    kind IN ('hospital', 'day_hospital', 'alternative', 'housing')
  ),
  CONSTRAINT care_facilities_housing_type_valid CHECK (
    housing_type IN ('', 'hostel', 'protected', 'supportive_community', 'independent')
  ),
  CONSTRAINT care_facilities_alternative_type_valid CHECK (
    alternative_type IN ('', 'home_hospital', 'balancing_home', 'safe_house', 'crisis_team')
  ),
  CONSTRAINT care_facilities_name_len CHECK (
    char_length(btrim(name_he)) >= 1 AND char_length(name_he) <= 200
    AND char_length(name_en) <= 200 AND char_length(region) <= 200
    AND char_length(address) <= 300 AND char_length(phone) <= 80
    AND char_length(notes) <= 2000
  )
);

COMMENT ON TABLE care_facilities IS
  'Shared list of hospitals, day programs, hospital alternatives, and housing. Seeded from directory cards and pins; not a complete national inventory.';

CREATE TABLE IF NOT EXISTS care_hospitalizations (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id             UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  created_by_user_id  UUID        REFERENCES users (id) ON DELETE SET NULL,
  facility_id         UUID        REFERENCES care_facilities (id) ON DELETE SET NULL,
  free_name           TEXT        NOT NULL DEFAULT '',
  stay_kind           TEXT        NOT NULL,
  alternative_type    TEXT        NOT NULL DEFAULT '',
  started_on          DATE        NOT NULL,
  ended_on            DATE,
  notes               TEXT        NOT NULL DEFAULT '',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_hospitalizations_kind_valid CHECK (stay_kind IN ('inpatient', 'day', 'alternative')),
  CONSTRAINT care_hospitalizations_alt_valid CHECK (
    alternative_type IN ('', 'home_hospital', 'balancing_home', 'safe_house', 'crisis_team')
  ),
  CONSTRAINT care_hospitalizations_alt_required CHECK (
    stay_kind <> 'alternative' OR alternative_type <> ''
  ),
  CONSTRAINT care_hospitalizations_place CHECK (
    facility_id IS NOT NULL OR char_length(btrim(free_name)) >= 1
  ),
  CONSTRAINT care_hospitalizations_dates CHECK (ended_on IS NULL OR ended_on >= started_on),
  CONSTRAINT care_hospitalizations_text_len CHECK (
    char_length(free_name) <= 200 AND char_length(notes) <= 2000
  )
);

CREATE INDEX IF NOT EXISTS care_hospitalizations_file_idx
  ON care_hospitalizations (file_id, started_on DESC);

CREATE TABLE IF NOT EXISTS care_housing_stays (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id             UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  created_by_user_id  UUID        REFERENCES users (id) ON DELETE SET NULL,
  facility_id         UUID        REFERENCES care_facilities (id) ON DELETE SET NULL,
  free_name           TEXT        NOT NULL DEFAULT '',
  housing_type        TEXT        NOT NULL,
  started_on          DATE        NOT NULL,
  ended_on            DATE,
  notes               TEXT        NOT NULL DEFAULT '',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_housing_stays_type_valid CHECK (
    housing_type IN ('hostel', 'protected', 'supportive_community', 'independent')
  ),
  CONSTRAINT care_housing_stays_place CHECK (
    facility_id IS NOT NULL OR char_length(btrim(free_name)) >= 1
  ),
  CONSTRAINT care_housing_stays_dates CHECK (ended_on IS NULL OR ended_on >= started_on),
  CONSTRAINT care_housing_stays_text_len CHECK (
    char_length(free_name) <= 200 AND char_length(notes) <= 2000
  )
);

CREATE INDEX IF NOT EXISTS care_housing_stays_file_idx
  ON care_housing_stays (file_id, started_on DESC);

CREATE TABLE IF NOT EXISTS care_hospitalization_contacts (
  hospitalization_id  UUID NOT NULL REFERENCES care_hospitalizations (id) ON DELETE CASCADE,
  contact_id          UUID NOT NULL REFERENCES care_contacts (id) ON DELETE CASCADE,
  PRIMARY KEY (hospitalization_id, contact_id)
);

CREATE TABLE IF NOT EXISTS care_housing_contacts (
  housing_stay_id  UUID NOT NULL REFERENCES care_housing_stays (id) ON DELETE CASCADE,
  contact_id       UUID NOT NULL REFERENCES care_contacts (id) ON DELETE CASCADE,
  PRIMARY KEY (housing_stay_id, contact_id)
);

CREATE TABLE IF NOT EXISTS care_disabilities (
  id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id              UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  created_by_user_id   UUID        REFERENCES users (id) ON DELETE SET NULL,
  body                 TEXT        NOT NULL,
  mental_percent       TEXT        NOT NULL DEFAULT '',
  general_percent      TEXT        NOT NULL DEFAULT '',
  incapacity_percent   TEXT        NOT NULL DEFAULT '',
  temporary            BOOLEAN     NOT NULL DEFAULT false,
  decision_on          DATE,
  valid_until          DATE,
  notes                TEXT        NOT NULL DEFAULT '',
  legacy_rights_id     UUID        REFERENCES care_rights (id) ON DELETE SET NULL,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_disabilities_body_valid CHECK (body IN ('btl', 'personal_track', 'mod', 'other')),
  CONSTRAINT care_disabilities_text_len CHECK (
    char_length(mental_percent) <= 20 AND char_length(general_percent) <= 20
    AND char_length(incapacity_percent) <= 20 AND char_length(notes) <= 2000
  )
);

CREATE INDEX IF NOT EXISTS care_disabilities_file_idx
  ON care_disabilities (file_id, created_at DESC);

CREATE TABLE IF NOT EXISTS care_baskets (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id             UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  created_by_user_id  UUID        REFERENCES users (id) ON DELETE SET NULL,
  status              TEXT        NOT NULL DEFAULT 'not_started',
  decision_on         DATE,
  valid_until         DATE,
  notes               TEXT        NOT NULL DEFAULT '',
  legacy_rights_id    UUID        REFERENCES care_rights (id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_baskets_status_valid CHECK (
    status IN (
      'not_started', 'applied', 'waiting_committee', 'committee_held',
      'approved', 'rejected', 'appeal_planned', 'appeal_filed', 'temporary', 'closed'
    )
  ),
  CONSTRAINT care_baskets_notes_len CHECK (char_length(notes) <= 2000)
);

CREATE INDEX IF NOT EXISTS care_baskets_file_idx ON care_baskets (file_id, created_at DESC);

CREATE TABLE IF NOT EXISTS care_basket_services (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id             UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  basket_id           UUID        NOT NULL REFERENCES care_baskets (id) ON DELETE CASCADE,
  created_by_user_id  UUID        REFERENCES users (id) ON DELETE SET NULL,
  service_type        TEXT        NOT NULL,
  status              TEXT        NOT NULL,
  facility_id         UUID        REFERENCES care_facilities (id) ON DELETE SET NULL,
  free_name           TEXT        NOT NULL DEFAULT '',
  housing_stay_id     UUID        REFERENCES care_housing_stays (id) ON DELETE SET NULL,
  started_on          DATE,
  ended_on            DATE,
  notes               TEXT        NOT NULL DEFAULT '',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_basket_services_type_valid CHECK (
    service_type IN (
      'housing', 'employment', 'education', 'leisure', 'mentoring', 'support', 'coordination', 'other'
    )
  ),
  CONSTRAINT care_basket_services_status_valid CHECK (status IN ('past', 'current', 'waiting')),
  CONSTRAINT care_basket_services_dates CHECK (ended_on IS NULL OR started_on IS NULL OR ended_on >= started_on),
  CONSTRAINT care_basket_services_text_len CHECK (
    char_length(free_name) <= 200 AND char_length(notes) <= 2000
  )
);

CREATE INDEX IF NOT EXISTS care_basket_services_file_idx
  ON care_basket_services (file_id, basket_id);

CREATE TABLE IF NOT EXISTS care_facility_suggestions (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  file_id      UUID        NOT NULL REFERENCES care_files (id) ON DELETE CASCADE,
  user_id      UUID        REFERENCES users (id) ON DELETE SET NULL,
  context      TEXT        NOT NULL,
  free_text    TEXT        NOT NULL,
  facility_id  UUID        REFERENCES care_facilities (id) ON DELETE SET NULL,
  target_table TEXT        NOT NULL,
  target_id    UUID        NOT NULL,
  status       TEXT        NOT NULL DEFAULT 'open',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT care_facility_suggestions_context_valid CHECK (
    context IN ('hospitalization', 'housing', 'basket')
  ),
  CONSTRAINT care_facility_suggestions_status_valid CHECK (
    status IN ('open', 'attached', 'dismissed')
  ),
  CONSTRAINT care_facility_suggestions_text_len CHECK (
    char_length(btrim(free_text)) >= 1 AND char_length(free_text) <= 200
  )
);

CREATE INDEX IF NOT EXISTS care_facility_suggestions_open_idx
  ON care_facility_suggestions (status, context, created_at DESC);

COMMENT ON TABLE care_facility_suggestions IS
  'A place name typed in a personal file. Open until an admin attaches it to a catalog row or dismisses it.';

ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS hospitalization_id UUID REFERENCES care_hospitalizations (id) ON DELETE CASCADE;
ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS housing_stay_id UUID REFERENCES care_housing_stays (id) ON DELETE CASCADE;
ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS disability_id UUID REFERENCES care_disabilities (id) ON DELETE CASCADE;
ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS basket_id UUID REFERENCES care_baskets (id) ON DELETE CASCADE;
ALTER TABLE care_documents ADD COLUMN IF NOT EXISTS doc_role TEXT NOT NULL DEFAULT '';

ALTER TABLE care_documents DROP CONSTRAINT IF EXISTS care_documents_doc_role_valid;
ALTER TABLE care_documents ADD CONSTRAINT care_documents_doc_role_valid CHECK (
  doc_role IN ('', 'release_letter', 'decision', 'protocol', 'other')
);

ALTER TABLE care_documents DROP CONSTRAINT IF EXISTS care_documents_one_parent;
ALTER TABLE care_documents ADD CONSTRAINT care_documents_one_parent CHECK (
  (CASE WHEN hospitalization_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN housing_stay_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN disability_id IS NULL THEN 0 ELSE 1 END)
  + (CASE WHEN basket_id IS NULL THEN 0 ELSE 1 END) <= 1
);

ALTER TABLE care_committees ADD COLUMN IF NOT EXISTS disability_id UUID REFERENCES care_disabilities (id) ON DELETE SET NULL;
ALTER TABLE care_committees ADD COLUMN IF NOT EXISTS basket_id UUID REFERENCES care_baskets (id) ON DELETE SET NULL;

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

DROP TRIGGER IF EXISTS care_hospitalization_contacts_file ON care_hospitalization_contacts;
CREATE TRIGGER care_hospitalization_contacts_file
  BEFORE INSERT OR UPDATE ON care_hospitalization_contacts
  FOR EACH ROW EXECUTE FUNCTION care_touch_same_file();

DROP TRIGGER IF EXISTS care_housing_contacts_file ON care_housing_contacts;
CREATE TRIGGER care_housing_contacts_file
  BEFORE INSERT OR UPDATE ON care_housing_contacts
  FOR EACH ROW EXECUTE FUNCTION care_touch_same_file();

DROP TRIGGER IF EXISTS care_documents_parent_file ON care_documents;
CREATE TRIGGER care_documents_parent_file
  BEFORE INSERT OR UPDATE ON care_documents
  FOR EACH ROW EXECUTE FUNCTION care_touch_same_file();

DROP TRIGGER IF EXISTS care_committees_link_file ON care_committees;
CREATE TRIGGER care_committees_link_file
  BEFORE INSERT OR UPDATE ON care_committees
  FOR EACH ROW EXECUTE FUNCTION care_touch_same_file();

DROP TRIGGER IF EXISTS care_basket_services_file ON care_basket_services;
CREATE TRIGGER care_basket_services_file
  BEFORE INSERT OR UPDATE ON care_basket_services
  FOR EACH ROW EXECUTE FUNCTION care_touch_same_file();

ALTER TABLE care_grants DROP CONSTRAINT IF EXISTS care_grants_sections_valid;
ALTER TABLE care_grants ADD CONSTRAINT care_grants_sections_valid CHECK (
  cardinality(sections) >= 1
  AND sections <@ ARRAY[
    'timeline','documents','medications','contacts','notes',
    'rights','profile','family','diagnoses','therapy','activity','intake','labs',
    'hospitalizations','housing'
  ]::text[]
);

ALTER TABLE care_share_links DROP CONSTRAINT IF EXISTS care_share_links_sections_valid;
ALTER TABLE care_share_links ADD CONSTRAINT care_share_links_sections_valid CHECK (
  cardinality(sections) >= 1
  AND sections <@ ARRAY[
    'timeline','documents','medications','contacts','notes',
    'rights','profile','family','diagnoses','therapy','activity','intake','labs',
    'hospitalizations','housing'
  ]::text[]
);

ALTER TABLE email_outbox DROP CONSTRAINT IF EXISTS email_outbox_kind_valid;
ALTER TABLE email_outbox ADD CONSTRAINT email_outbox_kind_valid
  CHECK (kind IN (
    'confirm', 'immediate', 'weekly', 'question_admin',
    'care_otp', 'care_grant_invite', 'care_grant_accepted', 'care_grant_revoked',
    'care_committee_reminder', 'care_share_otp',
    'register_admin',
    'reset',
    'facility_suggestion'
  ));

INSERT INTO care_disabilities (
  file_id, created_by_user_id, body,
  mental_percent, general_percent, incapacity_percent,
  temporary, valid_until, notes, legacy_rights_id, created_at, updated_at
)
SELECT
  file_id,
  created_by_user_id,
  'other',
  CASE WHEN kind = 'disability_mental' THEN percent_a ELSE '' END,
  CASE WHEN kind = 'disability_general' THEN percent_a ELSE '' END,
  CASE
    WHEN kind = 'work_incapacity' THEN CASE WHEN btrim(percent_a) <> '' THEN percent_a ELSE percent_b END
    WHEN kind = 'disability_mental' THEN percent_b
    ELSE ''
  END,
  status = 'temporary',
  valid_until,
  left(btrim(concat_ws(E'\n', NULLIF(btrim(summary), ''), NULLIF(btrim(notes), ''))), 2000),
  id,
  created_at,
  updated_at
FROM care_rights
WHERE kind IN ('disability_mental', 'disability_general', 'work_incapacity')
  AND NOT EXISTS (
    SELECT 1 FROM care_disabilities d WHERE d.legacy_rights_id = care_rights.id
  );

INSERT INTO care_baskets (
  file_id, created_by_user_id, status, valid_until, notes, legacy_rights_id, created_at, updated_at
)
SELECT
  file_id,
  created_by_user_id,
  status,
  valid_until,
  left(btrim(concat_ws(E'\n', NULLIF(btrim(summary), ''), NULLIF(btrim(notes), ''))), 2000),
  id,
  created_at,
  updated_at
FROM care_rights
WHERE kind = 'rehab_basket'
  AND NOT EXISTS (
    SELECT 1 FROM care_baskets b WHERE b.legacy_rights_id = care_rights.id
  );

-- Facility seed (programs and organizations already named on the site, plus housing pins).
-- Generated from the directory. Do not regenerate unless asked.

INSERT INTO care_facilities (
  kind, housing_type, alternative_type, name_he, name_en, region, address, phone, notes, directory_row
) VALUES
  ('housing', '', '', 'משרד הבריאות', '', 'כל הארץ', '', '*5400', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 5),
  ('housing', '', '', 'אנוש', '', 'כל הארץ', '', '*5873', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 6),
  ('housing', 'protected', '', 'קידום', '', 'כל הארץ', '', '1-800-800-747', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 7),
  ('housing', '', '', 'ידיד נפש', '', 'כל הארץ', '', '*2091', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 8),
  ('housing', '', '', 'אור לנפש', '', 'ירושלים, בית שמש, מודיעין, קריית ספר, חשמונאים', '', '02-6223294', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 9),
  ('hospital', '', '', 'משרד הבריאות', '', 'כל הארץ', '', '', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 38),
  ('alternative', '', '', 'אגף השיקום, משרד הבטחון', '', 'באר שבע, ירושלים, טירת הכרמל, תל השומר, באר יעקב', '', '052-4614896', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 39),
  ('alternative', '', 'crisis_team', 'שרן רפואה עד הבית', '', '', '', '03-7545938', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 40),
  ('alternative', '', 'home_hospital', 'שרן רפואה עד הבית', '', 'כל הארץ', '', '1-700-508-586', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 43),
  ('alternative', '', '', 'שרן רפואה עד הבית', '', 'תל אביב, חיפה, רמת גן, גבעתיים, חולון, ראשון לציון, הרצליה, נתניה, רמת השרון, כפר סבא, פתח תקווה, רעננה, מודיעין, באר שבע, אשקלון, עמק יזרעאל, טבעון, פרדס חנה', '', '03-7545928', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 45),
  ('alternative', '', 'home_hospital', 'צבר רפואה', '', '', '', '*2590', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 48),
  ('alternative', '', 'balancing_home', 'משרד הבריאות', '', 'כל הארץ', '', '*5400', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 53),
  ('housing', '', '', 'חברת נתן', '', 'כל הארץ', '', '072-3926558', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 74),
  ('alternative', '', '', 'המרכז הירושלמי לבריאות הנפש', '', 'ירושלים', '', '1599-50-60-80', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 78),
  ('alternative', '', '', 'שרן רפואה עד הבית', '', 'מרכז, ירושלים', '', '050-6222026', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 79),
  ('housing', '', '', 'האגודה לבריאות הציבור', '', 'כל הארץ', '', '02-5656900', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 278),
  ('day_hospital', '', '', 'בית רעים', '', 'נתניה (אזור התעשייה פולג)', '', '09-8851290', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 279),
  ('hospital', '', '', 'בדרכי (מרחבים, באר יעקב)', '', 'באר יעקב, על-אזורית', '', '08-9258241', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 292),
  ('hospital', '', '', 'לצידך (מרחבים, באר יעקב)', '', 'באר יעקב, כל הארץ', '', '08-9258391', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 293),
  ('housing', '', '', 'עמותת גוונים', '', 'לוד, יוקנעם, עפולה, שדרות, טירת כרמל', '', '*9913', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 296),
  ('day_hospital', '', '', 'מעון ירושלים (המרכז הירושלמי לבריאות הנפש)', '', 'ארנונה, ירושלים', '', '02-6732672', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 297),
  ('day_hospital', '', '', 'ויניק — טיפול יום מבוגרים (כללית)', '', 'טלביה, ירושלים', '', '02-5608333', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 298),
  ('day_hospital', '', '', 'איכילוב — טיפול יום נוירופסיכיאטרי', '', 'תל אביב', '', '03-6973485', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 299),
  ('day_hospital', '', '', 'מעייני הישועה', '', '', '', '073-3398031', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 300),
  ('day_hospital', '', '', 'רמב״ם — היחידה לטיפול יום', '', '', '', '04-7773032', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 301),
  ('day_hospital', '', '', 'הלל יפה — יחידת טיפול יום מבוגרים', '', 'חדרה', '', '04-7744717', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 302),
  ('day_hospital', '', '', 'כללית — טיפול יום מבוגרים, יפו', '', 'יפו, תל אביב', '', '03-5151125', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 303),
  ('day_hospital', '', '', 'משרד הבריאות', '', 'כל הארץ', '', '*5400', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 304),
  ('day_hospital', '', '', 'אשפוז יום, המרכז הירושלמי לבריאות הנפש', '', 'כפר שאול, ירושלים', '', '02-6551303', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 309),
  ('day_hospital', '', '', 'לוטוס (כפר שאול)', '', 'כפר שאול, ירושלים', '', '02-6551303', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 310),
  ('day_hospital', '', '', 'קפלן — טיפול יום פסיכיאטרי', '', 'רחובות', '', '08-9441670', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 311),
  ('day_hospital', '', '', 'גהה — מחלקה ח׳', '', 'פתח תקווה', '', '03-9258113', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 312),
  ('day_hospital', '', '', 'חופים (איכילוב)', '', 'תל אביב', '', '', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 313),
  ('day_hospital', '', '', 'הדסה — טיפול יום ואשפוז יום', '', 'עין כרם, ירושלים', '', '02-6779203', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 314),
  ('day_hospital', '', '', 'ברזילי — טיפול יום', '', 'אשקלון', '', '08-6745510', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 315),
  ('day_hospital', '', '', 'זיו — טיפול יום', '', 'צפת', '', '04-6828475', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 316),
  ('day_hospital', '', '', 'מזרע — טיפול יום', '', 'עכו', '', '04-9559655', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 317),
  ('day_hospital', '', '', 'העמק — טיפול יום', '', 'עפולה', '', '04-6426061', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 318),
  ('day_hospital', '', '', 'האנגלי בנצרת — אשפוז יום', '', 'נצרת', '', '04-6028817', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 319),
  ('day_hospital', '', '', 'נהריה — אשפוז יום', '', 'נהריה', '', '04-9850494', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 320),
  ('day_hospital', '', '', 'באר שבע — טיפול יום', '', 'באר שבע', '', '08-6401697', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 321),
  ('day_hospital', '', '', 'סורוקה — טיפול יום', '', 'באר שבע', '', '08-6400351', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 322),
  ('day_hospital', '', '', 'באר יעקב — טיפול יום', '', 'לוד', '', '08-9150208', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 323),
  ('day_hospital', '', '', 'שלוותה — טיפול יום', '', 'הוד השרון', '', '09-7478555', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 324),
  ('day_hospital', '', '', 'שניידר — אשפוז יום', '', 'פתח תקווה', '', '03-9253617', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 325),
  ('day_hospital', '', '', 'אברבנאל — טיפול יום', '', 'בת ים', '', '03-5552626', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 326),
  ('day_hospital', '', '', 'בארי — טיפול יום', '', 'בני ברק', '', '03-6714700', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 327),
  ('day_hospital', '', '', 'שיבא — אשפוז יום', '', 'תל השומר', '', '03-5302466', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 328),
  ('day_hospital', '', '', 'בית דניאלה', '', 'צור הדסה, מושב שיבולים', '', '055-5515788', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 329),
  ('day_hospital', '', '', 'עוגנים (איזונפש)', '', 'יבנה', '', '08-9574666', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 330),
  ('day_hospital', '', '', 'קידום השביל (חולון)', '', 'חולון', '', '054-8689359', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 331),
  ('day_hospital', '', '', 'מסאחה (חמרה)', '', 'חמרה', '', '053-4872986', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 332),
  ('day_hospital', '', '', 'גשר לתקווה (כרמיאל)', '', 'כרמיאל', '', '050-3983888', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 333),
  ('day_hospital', '', '', 'רגעים (מגדל העמק)', '', 'מגדל העמק', '', '050-5504444', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 334),
  ('day_hospital', '', '', 'אופק רם (עכו)', '', 'עכו', '', '04-6702222', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 335),
  ('day_hospital', '', '', 'מעיין הנפש (קריית אתא)', '', 'קריית אתא', '', '055-5622590', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 336),
  ('day_hospital', '', '', 'קרני השמש (איזונפש)', '', 'יבנה', '', '08-9574666', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 337),
  ('day_hospital', '', '', 'שער מנשה — אשפוז יום', '', 'שער מנשה', '', '04-6278111', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 339),
  ('day_hospital', '', '', 'שער מנשה — טראומה מינית', '', 'שער מנשה, כל הארץ', '', '04-6278723', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 340),
  ('day_hospital', '', '', 'לב השרון — טראומה מינית', '', 'לב השרון', '', '09-8981111', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 341),
  ('hospital', '', '', 'מגן (איכילוב)', '', 'תל אביב, כל הארץ', '', '', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 342),
  ('alternative', '', '', 'אגף השיקום, משרד הבטחון', '', 'כל הארץ', '', '*8944', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 758),
  ('alternative', '', '', 'אגף השיקום, משרד הבטחון', '', 'חופית', '', '', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 761),
  ('alternative', '', 'balancing_home', 'אגף השיקום, משרד הבטחון', '', 'רחובות, באר שבע, תל אביב, הרצליה, מטע, לוד, ירושלים, כפר יונה, חדרה, קיסריה, קריית אתא, כרמיאל, מגדל העמק, סוואעד חמירה, הרדוף, יבנה, אבן יהודה, בני דרור', '', '', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 762),
  ('alternative', '', 'balancing_home', 'רוח ים', '', 'הרצליה', '', '050-5923086', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 778),
  ('alternative', '', 'balancing_home', 'רוח ים פרובנס', '', 'הרצליה', '', '055-6698519', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 779),
  ('alternative', '', 'balancing_home', 'אלמה', '', 'צהלה, תל אביב', '', '054-2180866', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 782),
  ('alternative', '', '', 'מרכז חוה', '', 'תל השומר', '', '03-5303352', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 783),
  ('alternative', '', 'balancing_home', 'השביל', '', 'חולון', '', '054-8689359', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 791),
  ('alternative', '', 'balancing_home', 'תקווה על ההר', '', 'מכמנים', '', '058-6607677', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 792),
  ('alternative', '', 'balancing_home', 'בית תמר', '', 'אופקים', '', '08-9920725', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 793),
  ('alternative', '', 'balancing_home', 'מרלן', '', 'הוד השרון', '', '054-5080183', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 794),
  ('hospital', '', '', 'שיבא — ילדים ג׳', '', 'תל השומר', '', '03-5302690', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 795),
  ('hospital', '', '', 'מעייני הישועה', '', 'בני ברק', '', '073-3398126', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 796),
  ('housing', 'protected', '', 'איכות בשיקום — דיור מוגן', '', '', 'המשביר 1, חולון', '03-9133099', 'מקום מהמפה באתר. אפשר לעדכן או להסתיר.', 67),
  ('housing', 'hostel', '', 'איכות בשיקום — הוסטל וקהילה תומכת', '', '', 'הנביאים 55 ו-55א, חולון', '03-5585887', 'מקום מהמפה באתר. אפשר לעדכן או להסתיר.', 67)
ON CONFLICT (seed_key) DO NOTHING;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-08-personal-file-stays',
  DATE '2026-12-08',
  'אשפוזים, דיור וסיכום בתיק האישי',
  'בתיק האישי יש מסך סיכום שנפתח מיד. אפשר לרשום אשפוז, אשפוז יום וחלופת אשפוז, וגם דיור, עם תאריכים, מכתב שחרור או מסמך, וקישור לאיש קשר. נכות וסל שיקום, עם המסמכים והשירותים בעבר, בהווה וברשימת המתנה, מחליפים את מיצוי הזכויות. יומן הגישה יושב בתוך הגדרות, בטבלה סגורה, ומחיקת התיק או החשבון עברה לשם.',
  'ui',
  '{}',
  '{}',
  '169_personal_file_stays.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
