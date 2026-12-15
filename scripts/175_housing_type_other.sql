-- Migration 175 (15 Dec 2026)
-- Personal file: a housing stay can be type "other".
-- Places that had no type are filed under the framework they actually run.
-- The Ministry of Health card is the rehabilitation basket, not a housing place, so it leaves the list.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

ALTER TABLE care_facilities DROP CONSTRAINT IF EXISTS care_facilities_housing_type_valid;
ALTER TABLE care_facilities ADD CONSTRAINT care_facilities_housing_type_valid CHECK (
  housing_type IN ('', 'hostel', 'protected', 'supportive_community', 'independent', 'other')
);

ALTER TABLE care_housing_stays DROP CONSTRAINT IF EXISTS care_housing_stays_type_valid;
ALTER TABLE care_housing_stays ADD CONSTRAINT care_housing_stays_type_valid CHECK (
  housing_type IN ('hostel', 'protected', 'supportive_community', 'independent', 'other')
);

UPDATE care_facilities
SET active = false, updated_at = now()
WHERE kind = 'housing' AND directory_row = 5 AND name_he = 'משרד הבריאות';

UPDATE care_facilities
SET name_he = 'אנוש — הוסטל', housing_type = 'hostel', updated_at = now()
WHERE kind = 'housing' AND directory_row = 6 AND name_he = 'אנוש';

UPDATE care_facilities
SET housing_type = 'protected', updated_at = now()
WHERE kind = 'housing' AND directory_row = 8 AND name_he = 'ידיד נפש' AND housing_type = '';

UPDATE care_facilities
SET housing_type = 'protected', updated_at = now()
WHERE kind = 'housing' AND directory_row = 9 AND name_he = 'אור לנפש' AND housing_type = '';

UPDATE care_facilities
SET housing_type = 'protected', updated_at = now()
WHERE kind = 'housing' AND directory_row = 74 AND name_he = 'חברת נתן' AND housing_type = '';

UPDATE care_facilities
SET housing_type = 'supportive_community', updated_at = now()
WHERE kind = 'housing' AND directory_row = 278 AND name_he = 'האגודה לבריאות הציבור' AND housing_type = '';

UPDATE care_facilities
SET housing_type = 'supportive_community', updated_at = now()
WHERE kind = 'housing' AND directory_row = 296 AND name_he = 'עמותת גוונים' AND housing_type = '';

INSERT INTO care_facilities (
  kind, housing_type, alternative_type, name_he, name_en, region, address, phone, notes, directory_row
) VALUES
  ('housing', 'protected', '', 'אנוש — דיור מוגן', '', 'כל הארץ', '', '*5873', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 6),
  ('housing', 'supportive_community', '', 'אנוש — קהילה תומכת', '', 'כל הארץ', '', '*5873', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 6),
  ('housing', 'independent', '', 'אנוש — דיור עצמאי', '', 'כל הארץ', '', '*5873', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 6),
  ('housing', 'supportive_community', '', 'חברת נתן — קהילה תומכת', '', 'כל הארץ', '', '072-3926558', 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.', 74)
ON CONFLICT (seed_key) DO NOTHING;

COMMIT;
