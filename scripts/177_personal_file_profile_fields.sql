-- Migration 177 (15 Dec 2026)
-- Personal details: first and last name, and short codes for gender and marital status.
-- Audit wording approved with the plan on 15.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

ALTER TABLE care_profile
  ADD COLUMN IF NOT EXISTS first_name TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS last_name TEXT NOT NULL DEFAULT '';

COMMENT ON COLUMN care_profile.first_name IS
  'Given name. full_name stays the two names joined so older readers still see one name.';
COMMENT ON COLUMN care_profile.last_name IS
  'Family name. full_name stays the two names joined so older readers still see one name.';

UPDATE care_profile AS p
SET
  first_name = split_part(n.clean, ' ', 1),
  last_name = CASE
    WHEN position(' ' IN n.clean) = 0 THEN ''
    ELSE substring(n.clean FROM position(' ' IN n.clean) + 1)
  END
FROM (
  SELECT file_id, btrim(regexp_replace(full_name, '\s+', ' ', 'g')) AS clean
  FROM care_profile
  WHERE btrim(first_name) = '' AND btrim(last_name) = '' AND btrim(full_name) <> ''
) AS n
WHERE p.file_id = n.file_id;

UPDATE care_profile
SET gender = CASE btrim(gender)
  WHEN 'זכר' THEN 'male'
  WHEN 'male' THEN 'male'
  WHEN 'Male' THEN 'male'
  WHEN 'MALE' THEN 'male'
  WHEN 'נקבה' THEN 'female'
  WHEN 'female' THEN 'female'
  WHEN 'Female' THEN 'female'
  WHEN 'FEMALE' THEN 'female'
  WHEN 'אחר' THEN 'other'
  WHEN 'other' THEN 'other'
  WHEN 'Other' THEN 'other'
  WHEN 'OTHER' THEN 'other'
  ELSE gender
END
WHERE btrim(gender) IN (
  'זכר', 'male', 'Male', 'MALE',
  'נקבה', 'female', 'Female', 'FEMALE',
  'אחר', 'other', 'Other', 'OTHER'
);

UPDATE care_profile
SET marital_status = CASE btrim(marital_status)
  WHEN 'רווק' THEN 'single'
  WHEN 'רווקה' THEN 'single'
  WHEN 'רווק/ה' THEN 'single'
  WHEN 'single' THEN 'single'
  WHEN 'Single' THEN 'single'
  WHEN 'SINGLE' THEN 'single'
  WHEN 'נשוי' THEN 'married'
  WHEN 'נשואה' THEN 'married'
  WHEN 'נשוי/אה' THEN 'married'
  WHEN 'married' THEN 'married'
  WHEN 'Married' THEN 'married'
  WHEN 'MARRIED' THEN 'married'
  WHEN 'גרוש' THEN 'divorced'
  WHEN 'גרושה' THEN 'divorced'
  WHEN 'גרוש/ה' THEN 'divorced'
  WHEN 'divorced' THEN 'divorced'
  WHEN 'Divorced' THEN 'divorced'
  WHEN 'DIVORCED' THEN 'divorced'
  WHEN 'אלמן' THEN 'widowed'
  WHEN 'אלמנה' THEN 'widowed'
  WHEN 'אלמן/ה' THEN 'widowed'
  WHEN 'widowed' THEN 'widowed'
  WHEN 'Widowed' THEN 'widowed'
  WHEN 'WIDOWED' THEN 'widowed'
  WHEN 'פרוד' THEN 'separated'
  WHEN 'פרודה' THEN 'separated'
  WHEN 'פרוד/ה' THEN 'separated'
  WHEN 'separated' THEN 'separated'
  WHEN 'Separated' THEN 'separated'
  WHEN 'SEPARATED' THEN 'separated'
  WHEN 'ידוע בציבור' THEN 'partner'
  WHEN 'ידועה בציבור' THEN 'partner'
  WHEN 'ידוע/ה בציבור' THEN 'partner'
  WHEN 'partner' THEN 'partner'
  WHEN 'Partner' THEN 'partner'
  WHEN 'PARTNER' THEN 'partner'
  ELSE marital_status
END
WHERE btrim(marital_status) IN (
  'רווק', 'רווקה', 'רווק/ה', 'single', 'Single', 'SINGLE',
  'נשוי', 'נשואה', 'נשוי/אה', 'married', 'Married', 'MARRIED',
  'גרוש', 'גרושה', 'גרוש/ה', 'divorced', 'Divorced', 'DIVORCED',
  'אלמן', 'אלמנה', 'אלמן/ה', 'widowed', 'Widowed', 'WIDOWED',
  'פרוד', 'פרודה', 'פרוד/ה', 'separated', 'Separated', 'SEPARATED',
  'ידוע בציבור', 'ידועה בציבור', 'ידוע/ה בציבור', 'partner', 'Partner', 'PARTNER'
);

ALTER TABLE care_profile DROP CONSTRAINT IF EXISTS care_profile_short_len;
ALTER TABLE care_profile ADD CONSTRAINT care_profile_short_len CHECK (
  char_length(full_name) <= 200 AND char_length(first_name) <= 200 AND char_length(last_name) <= 200
  AND char_length(national_id) <= 20
  AND char_length(gender) <= 40 AND char_length(marital_status) <= 40
  AND char_length(children_count) <= 40 AND char_length(phone) <= 80
  AND char_length(address) <= 400 AND char_length(city) <= 100
  AND char_length(country_of_birth) <= 100 AND char_length(aliyah_year) <= 10
  AND char_length(languages) <= 200 AND char_length(education) <= 400
  AND char_length(employment) <= 400 AND char_length(military) <= 400
  AND char_length(housing) <= 400 AND char_length(clinic_name) <= 200
  AND char_length(allergies) <= 1000 AND char_length(emergency_name) <= 200
  AND char_length(emergency_phone) <= 80 AND char_length(emergency_relation) <= 80
);

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-15-personal-details-fields',
  DATE '2026-12-15',
  'שדות קצרים בפרטים האישיים',
  'בפרטים האישיים השם מחולק לשם פרטי ושם משפחה. מגדר, מצב משפחתי, השכלה, תעסוקה, שירות, ארץ לידה, שפות וקרבה לאיש קשר נבחרים מרשימה, והשדות הקצרים יושבים כמה בשורה.',
  'ui',
  '{}',
  '{}',
  '177_personal_file_profile_fields.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
